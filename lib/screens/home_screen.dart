import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song_model.dart';
import '../repositories/song_repository.dart';
import '../utils/storage_manager.dart';
import '../utils/audio_handler.dart';
import '../widgets/song_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Song> _songs = [];
  List<Song> _allSongs = [];
  bool _isLoading = true;
  // ✅ NUEVO: progreso de extracción (0 de 0 = sin progreso que mostrar)
  int _progressDone = 0;
  int _progressTotal = 0;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSongsFromDB();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSongsFromDB() async {
    setState(() => _isLoading = true);
    // ✅ try/catch: si la BD falla, la pantalla no se queda cargando infinito
    try {
      final songs = await SongRepository().getAllSongs();
      if (!mounted) return;
      setState(() {
        _allSongs = songs;
        _songs = songs;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error cargando canciones: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _scanDevice() async {
    setState(() {
      _isLoading = true;
      _progressDone = 0;
      _progressTotal = 0;
    });
    // ✅ try/catch: si algo falla, el spinner no se queda colgado
    ScanResult result;
    try {
      result = await StorageManager().scanDeviceMusic(
        // ✅ NUEVO: porcentaje en vivo mientras extrae
        onProgress: (done, total) {
          if (!mounted) return;
          setState(() {
            _progressDone = done;
            _progressTotal = total;
          });
        },
      );
    } catch (e) {
      result = ScanResult([], 'Error al escanear: $e', ok: false);
    }
    _progressTotal = 0; // apaga la vista de porcentaje
    await _loadSongsFromDB();

    // ✅ Feedback visual del resultado
    if (mounted && result.message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor:
              result.ok ? const Color(0xFF1DB954) : Colors.redAccent,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _addFiles() async {
    setState(() {
      _isLoading = true;
      _progressDone = 0;
      _progressTotal = 0;
    });
    ScanResult result;
    try {
      result = await StorageManager().addFiles(
        onProgress: (done, total) {
          if (!mounted) return;
          setState(() {
            _progressDone = done;
            _progressTotal = total;
          });
        },
      );
    } catch (e) {
      result = ScanResult([], 'Error al agregar: $e', ok: false);
    }
    _progressTotal = 0; // apaga la vista de porcentaje
    await _loadSongsFromDB();

    if (mounted && result.message.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor:
              result.ok ? const Color(0xFF1DB954) : Colors.redAccent,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _deleteAllSongs() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title: const Text('¿Eliminar todas las canciones?',
            style: TextStyle(color: Colors.white)),
        content: const Text(
          'Se borrará la librería.\nLos archivos del teléfono NO se eliminarán.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar todo'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await SongRepository().deleteAllSongs();
      setState(() {
        _songs = [];
        _allSongs = [];
      });
    }
  }

  Future<void> _filterSongs(String query) async {
    if (query.isEmpty) {
      setState(() => _songs = _allSongs);
    } else {
      final filtered = await SongRepository().searchSongs(query);
      setState(() => _songs = filtered);
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioHandler = Provider.of<AudioHandler>(context);

    if (_isLoading) {
      // ✅ NUEVO: con extracción en curso muestra el porcentaje real
      if (_progressTotal > 0) {
        final pct = (_progressDone / _progressTotal * 100).round();
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CircularProgressIndicator(
                  value: _progressDone / _progressTotal,
                  color: const Color(0xFF1DB954),
                  backgroundColor: Colors.white12,
                  strokeWidth: 6,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '$pct%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Extrayendo $_progressDone de $_progressTotal canciones…',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
        );
      }
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1DB954)),
      );
    }

    return CustomScrollView(
      slivers: [
        // ── CABECERA COMPACTA MÓVIL ─────────────────────────────
        SliverToBoxAdapter(
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF5A4A3C), Color(0xFF121212)],
              ),
            ),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Librería Local',
                    style: TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 4),
                const Text(
                  'Mis Descargas',
                  // ✅ 32px en móvil, no 72px
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1DB954),
                        shape: const CircleBorder(),
                        padding: const EdgeInsets.all(12),
                      ),
                      onPressed: _songs.isNotEmpty
                          ? () => audioHandler.loadPlaylist(_songs)
                          : null,
                      child: const Icon(Icons.play_arrow,
                          color: Colors.black, size: 26),
                    ),
                    OutlinedButton.icon(
                      onPressed: _scanDevice,
                      icon: const Icon(Icons.phone_android,
                          color: Colors.white, size: 18),
                      label: const Text('Escanear',
                          style: TextStyle(color: Colors.white, fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white54)),
                    ),
                    OutlinedButton.icon(
                      onPressed: _addFiles,
                      icon: const Icon(Icons.audio_file,
                          color: Colors.white, size: 18),
                      label: const Text('Agregar',
                          style: TextStyle(color: Colors.white, fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white54)),
                    ),
                    OutlinedButton.icon(
                      onPressed: _deleteAllSongs,
                      icon: const Icon(Icons.delete_sweep,
                          color: Colors.redAccent, size: 18),
                      label: const Text('Limpiar',
                          style:
                              TextStyle(color: Colors.redAccent, fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent)),
                    ),
                    Text('• ${_songs.length} canciones',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ),

        // ── BUSCADOR ────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: TextField(
              controller: _searchController,
              onChanged: _filterSongs,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Buscar por título o artista...',
                hintStyle: const TextStyle(color: Colors.grey),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.white10,
                contentPadding: const EdgeInsets.all(0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(50.0),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),

        // ── LISTA ───────────────────────────────────────────────
        if (_songs.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No hay canciones.\nToca "Escanear" para buscar música en tu teléfono.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 12),
            sliver: SliverList.builder(
              itemCount: _songs.length,
              itemBuilder: (context, index) {
                final song = _songs[index];
                final isPlaying =
                    audioHandler.currentSong?.filePath == song.filePath;

                return SongTile(
                  song: song,
                  index: index,
                  isPlaying: isPlaying,
                  onDeleted: _loadSongsFromDB,
                  onTap: () {
                    final fullIndex = _allSongs.indexWhere(
                      (s) => s.filePath == song.filePath,
                    );
                    audioHandler.loadPlaylist(
                      _allSongs,
                      initialIndex: fullIndex != -1 ? fullIndex : 0,
                    );
                  },
                );
              },
            ),
          ),
      ],
    );
  }
}
