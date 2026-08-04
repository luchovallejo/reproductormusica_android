import 'dart:async';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:metadata_god/metadata_god.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import '../models/song_model.dart';
import '../repositories/song_repository.dart';
import 'cover_art_helper.dart';

// ✅ NUEVO: resultado con mensaje para mostrar al usuario
class ScanResult {
  final List<Song> songs;
  final String message;
  final bool ok;
  ScanResult(this.songs, this.message, {this.ok = true});
}

// ✅ NUEVO: callback de progreso (archivos procesados / total)
typedef ScanProgress = void Function(int done, int total);

class StorageManager {
  final SongRepository _songRepository = SongRepository();

  Future<PermissionStatus> _requestPermission() async {
    if (!Platform.isAndroid) return PermissionStatus.granted;

    final info = await DeviceInfoPlugin().androidInfo;
    final sdk = info.version.sdkInt;

    final permission = sdk >= 33 ? Permission.audio : Permission.storage;
    return await permission.request();
  }

  Future<ScanResult> scanDeviceMusic({ScanProgress? onProgress}) async {
    final status = await _requestPermission();

    // ✅ Si marcó "No volver a preguntar", lo llevamos a Ajustes
    if (status.isPermanentlyDenied) {
      await openAppSettings();
      return ScanResult(
        [],
        'Activa el permiso de "Música y audio" en Ajustes y vuelve a escanear',
        ok: false,
      );
    }
    if (!status.isGranted) {
      return ScanResult([], 'Permiso de música denegado', ok: false);
    }

    final foldersToScan = [
      Directory('/storage/emulated/0/Music'),
      Directory('/storage/emulated/0/Download'),
    ];

    // ✅ 1º recolectamos TODOS los archivos de audio para conocer el total
    // (necesario para poder reportar porcentaje de avance)
    final List<File> audioFiles = [];
    for (final dir in foldersToScan) {
      if (!dir.existsSync()) continue;

      List<FileSystemEntity> files;
      try {
        files = dir.listSync(recursive: true);
      } catch (e) {
        print('⚠️ No se pudo listar ${dir.path}: $e');
        continue;
      }

      audioFiles.addAll(files.whereType<File>().where((file) {
        final ext = p.extension(file.path).toLowerCase();
        return ['.mp3', '.flac', '.wav', '.m4a'].contains(ext);
      }));
    }

    final foundFiles = audioFiles.length;
    final List<Song> addedSongs = [];

    // ✅ 2º procesamos uno a uno reportando el avance
    int done = 0;
    onProgress?.call(done, foundFiles);
    for (final file in audioFiles) {
      // ✅ Cada archivo en su propio try/catch: uno corrupto
      // no debe abortar todo el escaneo
      try {
        // Si ya está en la librería, no la re-procesamos (re-escaneo rápido)
        final existing = await _songRepository.getSongByPath(file.path);
        if (existing == null) {
          final song = await _buildSongFromFile(file.path);
          if (song != null) {
            await _songRepository.addSong(song);
            addedSongs.add(song);
          }
        }
      } catch (e) {
        print('❌ Error agregando ${file.path}: $e');
      }
      done++;
      onProgress?.call(done, foundFiles);
    }

    // ✅ Mensajes claros según lo que pasó
    if (foundFiles == 0) {
      return ScanResult(
        [],
        'No se encontró música en las carpetas Música y Descargas del teléfono',
        ok: false,
      );
    }
    if (addedSongs.isEmpty) {
      return ScanResult(
        [],
        'Sin novedades: las $foundFiles canciones encontradas ya estaban en tu librería',
      );
    }
    return ScanResult(addedSongs, '${addedSongs.length} canciones agregadas');
  }

  Future<ScanResult> addFiles({ScanProgress? onProgress}) async {
    final result = await FilePicker.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
      dialogTitle: 'Selecciona archivos de música',
    );

    if (result == null || result.files.isEmpty) {
      return ScanResult([], '', ok: false); // canceló — sin mensaje
    }

    final List<Song> addedSongs = [];
    int alreadyInLibrary = 0;

    // ✅ Progreso: total conocido desde el picker
    final total = result.files.length;
    int done = 0;
    onProgress?.call(done, total);

    for (final file in result.files) {
      if (file.path == null) {
        done++;
        onProgress?.call(done, total);
        continue;
      }
      try {
        final existing = await _songRepository.getSongByPath(file.path!);
        if (existing != null) {
          alreadyInLibrary++;
        } else {
          final song = await _buildSongFromFile(file.path!);
          if (song != null) {
            await _songRepository.addSong(song);
            addedSongs.add(song);
          }
        }
      } catch (e) {
        print('❌ Error agregando ${file.path}: $e');
      }
      done++;
      onProgress?.call(done, total);
    }

    if (addedSongs.isEmpty) {
      if (alreadyInLibrary > 0) {
        return ScanResult([], 'Esas canciones ya estaban en tu librería');
      }
      return ScanResult([], 'No se pudieron agregar los archivos', ok: false);
    }
    return ScanResult(addedSongs, '${addedSongs.length} canciones agregadas');
  }

  // ✅ NUEVO: elegir canciones desde las carpetas del teléfono para una
  // playlist. Devuelve las canciones CON id (las registra en la librería
  // si aún no estaban; si ya estaban, las devuelve igual para poder
  // añadirlas a la playlist).
  Future<List<Song>> pickSongsFromDevice({ScanProgress? onProgress}) async {
    final result = await FilePicker.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
      dialogTitle: 'Selecciona canciones para la playlist',
    );

    if (result == null || result.files.isEmpty) return [];

    final List<Song> picked = [];
    final total = result.files.length;
    int done = 0;
    onProgress?.call(done, total);

    for (final file in result.files) {
      if (file.path == null) {
        done++;
        onProgress?.call(done, total);
        continue;
      }
      try {
        // ¿Ya está en la librería? La usamos directo (tiene id)
        var song = await _songRepository.getSongByPath(file.path!);
        if (song == null) {
          final built = await _buildSongFromFile(file.path!);
          if (built != null) {
            await _songRepository.addSong(built);
            // Releer para obtener el id asignado por la BD
            song = await _songRepository.getSongByPath(file.path!);
          }
        }
        if (song != null) picked.add(song);
      } catch (e) {
        print('❌ Error registrando ${file.path}: $e');
      }
      done++;
      onProgress?.call(done, total);
    }
    return picked;
  }

  // ✅ NUEVO: lee el año de canciones que se registraron antes de que
  // existiera la columna year (quedaron con year = 0) y lo guarda en la BD.
  Future<void> backfillYears(List<Song> songs,
      {ScanProgress? onProgress}) async {
    final total = songs.length;
    int done = 0;
    onProgress?.call(done, total);
    for (final song in songs) {
      try {
        final metadata = await MetadataGod.readMetadata(file: song.filePath)
            .timeout(const Duration(seconds: 5));
        final year = metadata.year ?? 0;
        if (year > 0) {
          await _songRepository.updateSongYear(song.filePath, year);
        }
      } catch (_) {
        // Sin metadatos legibles — se queda en 0
      }
      done++;
      onProgress?.call(done, total);
    }
  }

  Future<Song?> _buildSongFromFile(String filePath) async {
    try {
      final cleanTitle = p.basenameWithoutExtension(filePath);

      int durationMs = 0;
      String artist = 'Artista Desconocido';
      String album = 'Librería Local';
      int year = 0; // ✅ NUEVO

      try {
        // ✅ FIX CLAVE: timeout de 5s — si metadata_god se cuelga
        // con un archivo, seguimos con valores por defecto
        final metadata = await MetadataGod.readMetadata(file: filePath)
            .timeout(const Duration(seconds: 5));

        durationMs = metadata.durationMs?.toInt() ?? 0;
        year = metadata.year ?? 0; // ✅ NUEVO

        if (metadata.artist != null && metadata.artist!.trim().isNotEmpty) {
          artist = metadata.artist!.trim();
        }
        if (metadata.album != null && metadata.album!.trim().isNotEmpty) {
          album = metadata.album!.trim();
        }

        if (metadata.picture != null) {
          await CoverArtHelper.saveCover(filePath, metadata.picture!.data);
        }
      } on TimeoutException {
        print('⏱ Timeout leyendo metadatos de $filePath — usando defaults');
      } catch (_) {
        // Metadatos ilegibles — la canción se agrega igual
      }

      return Song(
        title: cleanTitle,
        artist: artist,
        album: album,
        filePath: filePath,
        duration: durationMs,
        year: year, // ✅ NUEVO
        dateAdded: DateTime.now().toIso8601String(), // ✅ NUEVO
      );
    } catch (e) {
      print('❌ Error leyendo $filePath: $e');
      return null;
    }
  }
}
