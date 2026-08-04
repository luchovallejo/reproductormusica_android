import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../repositories/playlist_repository.dart';
import '../repositories/song_repository.dart';
import '../utils/audio_handler.dart';
import '../utils/cover_art_helper.dart';
import '../widgets/playlist_card.dart';
import 'playlist_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({Key? key}) : super(key: key);

  @override
  // ✅ State público: MainScreen lo usa para refrescar al entrar al tab
  State<LibraryScreen> createState() => LibraryScreenState();
}

class LibraryScreenState extends State<LibraryScreen> {
  List<Playlist> _playlists = [];
  List<Song> _topSongs = [];
  // ✅ Carátula de la primera canción de cada playlist, resuelta aquí
  // (no dentro de la tarjeta) para que se actualice en cada recarga
  final Map<int, File?> _covers = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ✅ Llamado por MainScreen cuando el usuario entra al tab Biblioteca
  Future<void> refresh() => _loadData();

  Future<void> _loadData() async {
    // ✅ try/catch: si la BD falla, la pantalla no se queda cargando infinito
    try {
      final lists = await PlaylistRepository().getAllPlaylists();
      final top = await SongRepository().getTopPlayedSongs(limit: 30);

      // Carátula actual de cada playlist (primera canción según el orden)
      final Map<int, File?> covers = {};
      for (final pl in lists) {
        final first =
            await PlaylistRepository().getFirstSongFromPlaylist(pl.id!);
        final cover =
            first != null ? CoverArtHelper.getCoverFile(first.filePath) : null;
        // ✅ Purga el caché de imágenes: si el archivo cambió de contenido
        // (ej. cambiaste la carátula de esa canción) se vuelve a leer del disco
        if (cover != null) await FileImage(cover).evict();
        covers[pl.id!] = cover;
      }

      if (!mounted) return;
      setState(() {
        _playlists = lists;
        _topSongs = top;
        _covers
          ..clear()
          ..addAll(covers);
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error cargando la biblioteca: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _createPlaylist() async {
    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title:
            const Text('Nueva Playlist', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Nombre de la playlist',
            hintStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1DB954)),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Crear', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );

    if (name != null && name.isNotEmpty) {
      await PlaylistRepository().createPlaylist(name);
      _loadData();
    }
  }

  Future<void> _deletePlaylist(Playlist playlist) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title: Text('¿Eliminar "${playlist.name}"?',
            style: const TextStyle(color: Colors.white)),
        content: const Text(
          'Las canciones seguirán en tu librería.',
          style: TextStyle(color: Colors.white70),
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

    if (confirm == true) {
      await PlaylistRepository().deletePlaylist(playlist.id!);
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioHandler = Provider.of<AudioHandler>(context);

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF1DB954)),
      );
    }

    // ✅ Desliza hacia abajo para actualizar el ranking
    return RefreshIndicator(
      color: const Color(0xFF1DB954),
      backgroundColor: const Color(0xFF282828),
      onRefresh: _loadData,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ── TÍTULO ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
              child: Row(
                children: [
                  const Text(
                    'Tu Biblioteca',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.add, color: Colors.white, size: 28),
                    tooltip: 'Nueva playlist',
                    onPressed: _createPlaylist,
                  ),
                ],
              ),
            ),
          ),

          // ── SECCIÓN PLAYLISTS ───────────────────────────────
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                'TUS PLAYLISTS',
                style: TextStyle(
                    color: Colors.grey, fontSize: 12, letterSpacing: 1.5),
              ),
            ),
          ),
          if (_playlists.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No tienes playlists.\nToca + para crear una.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.78,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final playlist = _playlists[index];
                    return GestureDetector(
                      onLongPress: () => _deletePlaylist(playlist),
                      child: PlaylistCard(
                        playlist: playlist,
                        coverFile: _covers[playlist.id], // ✅ carátula fresca
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  PlaylistDetailScreen(playlist: playlist),
                            ),
                          ).then((_) => _loadData());
                        },
                      ),
                    );
                  },
                  childCount: _playlists.length,
                ),
              ),
            ),

          // ── SECCIÓN TOP 30 ──────────────────────────────────
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 28, 16, 12),
              child: Text(
                'TUS CANCIONES MÁS ESCUCHADAS',
                style: TextStyle(
                    color: Colors.grey, fontSize: 12, letterSpacing: 1.5),
              ),
            ),
          ),
          if (_topSongs.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 32),
                child: Text(
                  'Aún no hay ranking. Reproduce música (mínimo 30 segundos por canción) y desliza hacia abajo para actualizar.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 16),
              sliver: SliverList.builder(
                itemCount: _topSongs.length,
                itemBuilder: (context, index) {
                  final song = _topSongs[index];
                  final isPlaying =
                      audioHandler.currentSong?.filePath == song.filePath;
                  final cover = CoverArtHelper.getCoverFile(song.filePath);

                  return ListTile(
                    onTap: () {
                      // ✅ Reproduce dentro del contexto del Top 30
                      audioHandler.loadPlaylist(_topSongs, initialIndex: index);
                    },
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Posición en el ranking
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: index < 3
                                  ? const Color(0xFF1DB954) // top 3 en verde
                                  : Colors.grey,
                              fontSize: 14,
                              fontWeight: index < 3
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: cover != null
                              ? Image.file(cover,
                                  width: 40, height: 40, fit: BoxFit.cover)
                              : Container(
                                  width: 40,
                                  height: 40,
                                  color: Colors.grey[800],
                                  child: const Icon(Icons.music_note,
                                      color: Colors.white54, size: 18),
                                ),
                        ),
                      ],
                    ),
                    title: Text(
                      song.title,
                      style: TextStyle(
                        color:
                            isPlaying ? const Color(0xFF1DB954) : Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      // ✅ Muestra el conteo real
                      '${song.artist} • ${song.playCount} ${song.playCount == 1 ? "reproducción" : "reproducciones"}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: isPlaying
                        ? const Icon(Icons.equalizer,
                            color: Color(0xFF1DB954), size: 16)
                        : null,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
