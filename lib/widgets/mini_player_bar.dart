import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../screens/player_screen.dart';
import '../utils/audio_handler.dart';
import '../utils/cover_art_helper.dart';

class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({Key? key}) : super(key: key);

  void _openPlayer(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const PlayerScreen(),
        transitionsBuilder: (_, animation, __, child) {
          // ✅ Desliza desde abajo, estilo Spotify
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOut)),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioHandler>(
      builder: (context, audioHandler, _) {
        final song = audioHandler.currentSong;
        if (song == null) return const SizedBox.shrink();

        final File? cover = CoverArtHelper.getCoverFile(song.filePath);
        final total = audioHandler.totalDuration.inMilliseconds;
        final current = audioHandler.currentPosition.inMilliseconds;
        final progress = total > 0 ? (current / total).clamp(0.0, 1.0) : 0.0;

        return Container(
          height: 64,
          color: const Color(0xFF181818),
          child: Column(
            children: [
              LinearProgressIndicator(
                value: progress,
                minHeight: 2,
                backgroundColor: Colors.white12,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(Color(0xFF1DB954)),
              ),
              Expanded(
                child: Row(
                  children: [
                    // ── ZONA TOCABLE: abre el reproductor completo ──
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _openPlayer(context), // ✅ NUEVO
                        // ✅ NUEVO: swipe izquierda = siguiente, swipe derecha = anterior
                        onHorizontalDragEnd: (details) {
                          final velocity = details.primaryVelocity ?? 0;
                          if (velocity < -200) {
                            audioHandler.next();
                          } else if (velocity > 200) {
                            audioHandler.previous();
                          }
                        },
                        child: Row(
                          children: [
                            const SizedBox(width: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: cover != null
                                  ? Image.file(cover,
                                      width: 44, height: 44, fit: BoxFit.cover)
                                  : Container(
                                      width: 44,
                                      height: 44,
                                      color: Colors.grey[800],
                                      child: const Icon(Icons.music_note,
                                          color: Colors.white54, size: 20),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    song.title,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    song.artist,
                                    style: const TextStyle(
                                        color: Colors.grey, fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ── CONTROLES (fuera de la zona tocable) ──
                    IconButton(
                      icon: const Icon(Icons.skip_previous,
                          color: Colors.white, size: 26),
                      onPressed: audioHandler.previous,
                    ),
                    IconButton(
                      icon: Icon(
                        audioHandler.isPlaying
                            ? Icons.pause_circle_filled
                            : Icons.play_circle_filled,
                        color: Colors.white,
                        size: 36,
                      ),
                      onPressed: () => audioHandler.isPlaying
                          ? audioHandler.pause()
                          : audioHandler.play(),
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next,
                          color: Colors.white, size: 26),
                      onPressed: audioHandler.next,
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
