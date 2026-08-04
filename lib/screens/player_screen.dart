import 'dart:io';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../utils/audio_handler.dart';
import '../utils/cover_art_helper.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<AudioHandler>(
      builder: (context, audioHandler, _) {
        final song = audioHandler.currentSong;
        final File? cover =
            song != null ? CoverArtHelper.getCoverFile(song.filePath) : null;

        final total = audioHandler.totalDuration.inMilliseconds.toDouble();
        final maxVal = total > 0 ? total : 1.0;
        final currentVal = audioHandler.currentPosition.inMilliseconds
            .toDouble()
            .clamp(0.0, maxVal);

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF5A4A3C), Color(0xFF121212)],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    // ── BARRA SUPERIOR ────────────────────────────
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_down,
                              color: Colors.white, size: 32),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Expanded(
                          child: Text(
                            'REPRODUCIENDO',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                letterSpacing: 2),
                          ),
                        ),
                        const SizedBox(width: 48), // balance del IconButton
                      ],
                    ),
                    const Spacer(),

                    // ── CARÁTULA GRANDE ───────────────────────────
                    AspectRatio(
                      aspectRatio: 1,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: cover != null
                            ? Image.file(cover, fit: BoxFit.cover)
                            : Container(
                                color: const Color(0xFF282828),
                                child: const Icon(Icons.music_note,
                                    color: Color(0xFF1DB954), size: 100),
                              ),
                      ),
                    ),
                    const Spacer(),

                    // ── TÍTULO Y ARTISTA ──────────────────────────
                    Text(
                      song?.title ?? 'Sin reproducción',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      song?.artist ?? '',
                      style: const TextStyle(color: Colors.grey, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    // ── SLIDER DE PROGRESO ────────────────────────
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 4,
                        thumbShape:
                            const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape:
                            const RoundSliderOverlayShape(overlayRadius: 14),
                        activeTrackColor: Colors.white,
                        inactiveTrackColor: Colors.white24,
                        thumbColor: Colors.white,
                      ),
                      child: Slider(
                        min: 0.0,
                        max: maxVal,
                        value: currentVal,
                        onChanged: (v) => audioHandler
                            .seek(Duration(milliseconds: v.toInt())),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_fmt(audioHandler.currentPosition),
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12)),
                          Text(_fmt(audioHandler.totalDuration),
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),

                    // ── CONTROLES GRANDES ─────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.shuffle, size: 24),
                          color: audioHandler.isShuffle
                              ? const Color(0xFF1DB954)
                              : Colors.grey,
                          onPressed: audioHandler.toggleShuffle,
                        ),
                        IconButton(
                          icon: const Icon(Icons.skip_previous,
                              color: Colors.white, size: 40),
                          onPressed: audioHandler.previous,
                        ),
                        Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                          child: IconButton(
                            iconSize: 44,
                            icon: Icon(
                              audioHandler.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow,
                              color: Colors.black,
                            ),
                            onPressed: () => audioHandler.isPlaying
                                ? audioHandler.pause()
                                : audioHandler.play(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.skip_next,
                              color: Colors.white, size: 40),
                          onPressed: audioHandler.next,
                        ),
                        IconButton(
                          // ✅ Icono distinto cuando repite una sola canción
                          icon: Icon(
                            audioHandler.loopMode == LoopMode.one
                                ? Icons.repeat_one
                                : Icons.repeat,
                            size: 24,
                          ),
                          color: audioHandler.loopMode != LoopMode.off
                              ? const Color(0xFF1DB954)
                              : Colors.grey,
                          onPressed: audioHandler.toggleRepeat,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  }
}
