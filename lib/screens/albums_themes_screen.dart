import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song_model.dart';
import '../repositories/song_repository.dart';
import '../utils/cover_art_helper.dart';
import '../utils/theme_provider.dart';
import 'album_detail_screen.dart'; // ✅ NUEVO

class AlbumsThemesScreen extends StatefulWidget {
  const AlbumsThemesScreen({super.key}); // ✅ sin callback — navegación interna

  @override
  State<AlbumsThemesScreen> createState() => _AlbumsThemesScreenState();
}

class _AlbumsThemesScreenState extends State<AlbumsThemesScreen> {
  Map<String, Map<String, List<Song>>> _artistAlbums = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAlbums();
  }

  Future<void> _loadAlbums() async {
    final songs = await SongRepository().getAllSongs();
    final Map<String, Map<String, List<Song>>> result = {};

    for (final song in songs) {
      result.putIfAbsent(song.artist, () => {});
      result[song.artist]!.putIfAbsent(song.album, () => []);
      result[song.artist]![song.album]!.add(song);
    }

    if (!mounted) return;
    setState(() {
      _artistAlbums = result;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // ✅ Colores dinámicos del tema activo
    final theme = Provider.of<ThemeProvider>(context).current;

    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: theme.primaryColor),
      );
    }

    return RefreshIndicator(
      color: theme.primaryColor,
      backgroundColor: theme.surfaceColor,
      onRefresh: _loadAlbums,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          const Text(
            'Álbumes y Temas',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Explora tus álbumes y personaliza la apariencia de la app.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 24),

          // ── SECCIÓN ÁLBUMES ─────────────────────────────────
          const Text(
            'ÁLBUMES',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),

          if (_artistAlbums.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Text(
                'No hay álbumes aún. Añade canciones a tu librería.',
                style: TextStyle(color: Colors.grey),
              ),
            )
          else
            ..._artistAlbums.entries
                .map((e) => _buildArtistSection(context, e.key, e.value)),

          const SizedBox(height: 8),
          const Divider(color: Colors.white12),
          const SizedBox(height: 24),

          // ── SECCIÓN TEMAS ───────────────────────────────────
          const Text(
            'TEMAS DE LA APLICACIÓN',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 12,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Elige un tema para cambiar el aspecto visual de la aplicación.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          _buildThemesGrid(context),
        ],
      ),
    );
  }

  Widget _buildArtistSection(
    BuildContext context,
    String artist,
    Map<String, List<Song>> albums,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              const Icon(Icons.person, color: Colors.grey, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  artist,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 185,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: albums.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final albumName = albums.keys.elementAt(index);
              final albumSongs = albums[albumName]!;
              final coverFile =
                  CoverArtHelper.getCoverFile(albumSongs.first.filePath);

              return GestureDetector(
                // ✅ ADAPTACIÓN MÓVIL: abre el detalle del álbum
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AlbumDetailScreen(
                        albumName: albumName,
                        artist: artist,
                        songs: albumSongs,
                      ),
                    ),
                  );
                },
                child: SizedBox(
                  width: 140,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          color: Colors.grey[800],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: coverFile != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  coverFile,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Center(
                                    child: Icon(Icons.album,
                                        color: Colors.white54, size: 46),
                                  ),
                                ),
                              )
                            : const Center(
                                child: Icon(Icons.album,
                                    color: Colors.white54, size: 46),
                              ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        albumName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${albumSongs.length} ${albumSongs.length == 1 ? 'canción' : 'canciones'}',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  Widget _buildThemesGrid(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return GridView.count(
      crossAxisCount: 2, // ✅ 2 columnas en móvil (era 3 en desktop)
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: ThemeProvider.themes.map((theme) {
        final isSelected = themeProvider.current.id == theme.id;
        return GestureDetector(
          onTap: () => themeProvider.setTheme(theme.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? theme.primaryColor : Colors.white12,
                width: isSelected ? 2.5 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          theme.headerGradientStart,
                          theme.backgroundColor,
                        ],
                      ),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.primaryColor,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.check_circle,
                                color: Colors.white, size: 20),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  color: theme.surfaceColor,
                  child: Text(
                    theme.name,
                    style: TextStyle(
                      color: isSelected ? theme.primaryColor : Colors.white70,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
