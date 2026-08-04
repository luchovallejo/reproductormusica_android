import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song_model.dart';
import '../repositories/song_repository.dart';
import '../utils/audio_handler.dart';
import '../widgets/song_tile.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  List<Song> _results = [];
  bool _hasQuery = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ✅ Consulta la BD en cada tecla — siempre datos frescos,
  // aunque hayas agregado canciones en otro tab
  Future<void> _search(String query) async {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _results = [];
        _hasQuery = false;
      });
      return;
    }

    final results = await SongRepository().searchSongs(q);
    if (!mounted) return;
    setState(() {
      _results = results;
      _hasQuery = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final audioHandler = Provider.of<AudioHandler>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(
            'Buscar',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _controller,
            onChanged: _search,
            style: const TextStyle(color: Colors.black),
            decoration: InputDecoration(
              hintText: '¿Qué quieres escuchar?',
              hintStyle: const TextStyle(color: Colors.black54),
              prefixIcon: const Icon(Icons.search, color: Colors.black),
              // ✅ Sufijo para limpiar la búsqueda rápido
              suffixIcon: _hasQuery
                  ? IconButton(
                      icon: const Icon(Icons.close, color: Colors.black),
                      onPressed: () {
                        _controller.clear();
                        _search('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white, // blanco estilo Spotify
              contentPadding: const EdgeInsets.all(0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: !_hasQuery
              ? const Center(
                  child: Text(
                    'Busca por título o artista\nen tu librería local.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : _results.isEmpty
                  ? const Center(
                      child: Text(
                        'Sin resultados 🤷',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final song = _results[index];
                        final isPlaying =
                            audioHandler.currentSong?.filePath == song.filePath;

                        return SongTile(
                          song: song,
                          index: index,
                          isPlaying: isPlaying,
                          onDeleted: () => _search(_controller.text),
                          onTap: () async {
                            // ✅ Reproduce en el contexto de TODA la librería
                            // (mismo patrón que resolvió el bug en Windows)
                            final all = await SongRepository().getAllSongs();
                            final idx = all
                                .indexWhere((s) => s.filePath == song.filePath);
                            audioHandler.loadPlaylist(all,
                                initialIndex: idx != -1 ? idx : 0);
                          },
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
