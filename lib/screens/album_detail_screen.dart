import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song_model.dart';
import '../repositories/song_repository.dart';
import '../utils/audio_handler.dart';
import '../utils/cover_art_helper.dart';
import '../utils/theme_provider.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/song_tile.dart';

class AlbumDetailScreen extends StatefulWidget {
  final String albumName;
  final String artist;
  final List<Song> songs;

  const AlbumDetailScreen({
    Key? key,
    required this.albumName,
    required this.artist,
    required this.songs,
  }) : super(key: key);

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  late List<Song> _songs;

  @override
  void initState() {
    super.initState();
    _songs = widget.songs;
  }

  // Si eliminan una canción desde el menú ⋯, refresca la lista del álbum
  Future<void> _reload() async {
    final all = await SongRepository().getAllSongs();
    if (!mounted) return;
    setState(() {
      _songs = all
          .where(
              (s) => s.album == widget.albumName && s.artist == widget.artist)
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final audioHandler = Provider.of<AudioHandler>(context);
    final theme = Provider.of<ThemeProvider>(context).current;

    final File? cover = _songs.isNotEmpty
        ? CoverArtHelper.getCoverFile(_songs.first.filePath)
        : null;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  // ── CABECERA (usa el gradiente del tema activo) ──
                  SliverToBoxAdapter(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            theme.headerGradientStart,
                            theme.backgroundColor,
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(8, 8, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back,
                                color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          // Carátula centrada
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: cover != null
                                  ? Image.file(cover,
                                      width: 160,
                                      height: 160,
                                      fit: BoxFit.cover)
                                  : Container(
                                      width: 160,
                                      height: 160,
                                      color: Colors.grey[800],
                                      child: const Icon(Icons.album,
                                          color: Colors.white54, size: 60),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('ÁLBUM',
                                    style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                        letterSpacing: 2)),
                                Text(
                                  widget.albumName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.artist,
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 14),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: theme.primaryColor,
                                        shape: const CircleBorder(),
                                        padding: const EdgeInsets.all(12),
                                      ),
                                      onPressed: _songs.isNotEmpty
                                          ? () =>
                                              audioHandler.loadPlaylist(_songs)
                                          : null,
                                      child: const Icon(Icons.play_arrow,
                                          color: Colors.black, size: 26),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      '${_songs.length} canciones',
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── CANCIONES DEL ÁLBUM ──────────────────────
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
                          onDeleted: _reload,
                          onTap: () {
                            // ✅ Reproduce en el contexto del álbum
                            audioHandler.loadPlaylist(_songs,
                                initialIndex: index);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const MiniPlayerBar(),
          ],
        ),
      ),
    );
  }
}
