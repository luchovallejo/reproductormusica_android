import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/song_model.dart';
import '../repositories/playlist_repository.dart';
import '../repositories/song_repository.dart';
import '../utils/cover_art_helper.dart';

class SongTile extends StatelessWidget {
  final Song song;
  final int index;
  final bool isPlaying;
  final VoidCallback onTap;
  final VoidCallback? onDeleted; // ✅ NUEVO: callback para avisar al padre

  // ✅ Solo mostrar el tirador de arrastre en listas reordenables
  // (playlist). En Inicio/Buscar no hay reordenamiento y el icono confunde.
  final bool showDragHandle;

  const SongTile({
    Key? key,
    required this.song,
    required this.index,
    required this.isPlaying,
    required this.onTap,
    this.onDeleted, // ✅ opcional para no romper otros usos
    this.showDragHandle = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final duration = Duration(milliseconds: song.duration);
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');

    return ListTile(
      key: ValueKey(song.id ?? song.filePath),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      hoverColor: Colors.white10,
      onTap: onTap,
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            child: isPlaying
                ? const Icon(
                    Icons.equalizer,
                    color: Color(0xFF1DB954),
                    size: 16,
                  )
                : Text(
                    '${index + 1}',
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
          ),
          _buildCoverArt(song.filePath),
        ],
      ),
      title: Text(
        song.title,
        style: TextStyle(
          color: isPlaying ? const Color(0xFF1DB954) : Colors.white,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(song.artist, style: const TextStyle(color: Colors.grey)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$minutes:$seconds', style: const TextStyle(color: Colors.grey)),
          const SizedBox(width: 20),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: Colors.grey),
            color: const Color(0xFF282828),
            onSelected: (value) {
              if (value == 'add_playlist') {
                _showPlaylistsDialog(context);
              } else if (value == 'change_cover') {
                _pickCoverArt(context);
              } else if (value == 'delete') {
                _confirmDelete(context);
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem(
                value: 'add_playlist',
                child: Row(
                  children: [
                    Icon(Icons.playlist_add, color: Colors.white70, size: 18),
                    SizedBox(width: 10),
                    Text(
                      'Añadir a Playlist',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'change_cover',
                child: Row(
                  children: [
                    Icon(Icons.image, color: Colors.white70, size: 18),
                    SizedBox(width: 10),
                    Text(
                      'Cambiar carátula',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      color: Colors.redAccent,
                      size: 18,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Eliminar canción',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (showDragHandle) ...[
            const SizedBox(width: 4),
            // ✅ Zona táctil amplia (48px de alto) para agarrar con el dedo
            ReorderableDragStartListener(
              index: index,
              child: const SizedBox(
                width: 36,
                height: 48,
                child: Icon(
                  Icons.drag_handle,
                  color: Colors.grey,
                  size: 24,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ✅ NUEVO: diálogo de confirmación antes de eliminar
  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title: const Text(
          '¿Eliminar canción?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          '"${song.title}" se eliminará de tu librería.\nEl archivo en tu disco NO se borrará.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await SongRepository().deleteSong(song.id!);
      onDeleted?.call(); // ✅ Avisa al padre para que refresque la lista
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${song.title}" eliminada de la librería'),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _pickCoverArt(BuildContext context) async {
    final result = await FilePicker.pickFiles(
      dialogTitle: 'Selecciona una imagen de carátula',
      type: FileType.image,
      allowMultiple: false,
    );

    if (result == null ||
        result.files.isEmpty ||
        result.files.first.path == null) return;

    final imageBytes = await File(result.files.first.path!).readAsBytes();
    await CoverArtHelper.saveCover(song.filePath, imageBytes);

    final coverPath = CoverArtHelper.coverPathFor(song.filePath);
    FileImage(File(coverPath)).evict();

    onDeleted?.call();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Carátula actualizada para "${song.title}"'),
          backgroundColor: const Color(0xFF1DB954),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildCoverArt(String filePath) {
    final coverFile = CoverArtHelper.getCoverFile(filePath);
    if (coverFile != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Image.file(
          coverFile,
          width: 40,
          height: 40,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey[800],
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(Icons.music_note, color: Colors.white54),
          ),
        ),
      );
    }
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.grey[800],
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Icon(Icons.music_note, color: Colors.white54),
    );
  }

  Future<void> _showPlaylistsDialog(BuildContext context) async {
    final playlists = await PlaylistRepository().getAllPlaylists();
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title: const Text(
          'Seleccionar Playlist',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: 300,
          height: 300,
          child: playlists.isEmpty
              ? const Center(
                  child: Text(
                    'No hay playlists creadas.',
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  itemCount: playlists.length,
                  itemBuilder: (context, index) {
                    final playlist = playlists[index];
                    return ListTile(
                      title: Text(
                        playlist.name,
                        style: const TextStyle(color: Colors.white),
                      ),
                      onTap: () async {
                        await PlaylistRepository().addSongToPlaylist(
                          playlist.id!,
                          song.id!,
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Añadida a ${playlist.name}'),
                              backgroundColor: const Color(0xFF1DB954),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}
