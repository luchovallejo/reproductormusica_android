import 'dart:io';
import 'package:flutter/material.dart';
import '../models/playlist_model.dart';

// ✅ Ahora es Stateless: la carátula llega ya resuelta desde LibraryScreen.
// Antes la tarjeta cargaba su carátula UNA sola vez (initState) y solo la
// recargaba si cambiaba el id de la playlist — por eso la carátula no se
// actualizaba hasta reiniciar la app.
class PlaylistCard extends StatelessWidget {
  final Playlist playlist;
  final File? coverFile;
  final VoidCallback onTap;

  const PlaylistCard({
    Key? key,
    required this.playlist,
    required this.onTap,
    this.coverFile,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── CARÁTULA ──────────────────────────────────────────
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: coverFile != null
                  ? Image.file(
                      coverFile!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder(),
                    )
                  : _placeholder(),
            ),
          ),
          const SizedBox(height: 10),

          // ── NOMBRE DE LA PLAYLIST ─────────────────────────────
          Text(
            playlist.name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          const Text(
            'Playlist',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFF282828),
      child: Center(
        child: Icon(
          Icons.library_music,
          color: Colors.grey[600],
          size: 48,
        ),
      ),
    );
  }
}
