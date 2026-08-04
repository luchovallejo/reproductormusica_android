import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/playlist_model.dart';
import '../models/song_model.dart';
import '../repositories/playlist_repository.dart';
import '../repositories/song_repository.dart';
import '../utils/audio_handler.dart';
import '../utils/storage_manager.dart'; // ✅ NUEVO: agregar desde el teléfono
import '../widgets/mini_player_bar.dart';
import '../widgets/song_tile.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final Playlist playlist;

  const PlaylistDetailScreen({Key? key, required this.playlist})
      : super(key: key);

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  List<Song> _songs = [];
  bool _isLoading = true;

  // ✅ NUEVO: búsqueda dentro de la playlist
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  // ✅ NUEVO: modo selección múltiple
  bool _selectionMode = false;
  final Set<int> _selectedIds = {};

  // Canciones visibles según la búsqueda activa
  List<Song> get _visibleSongs {
    if (_query.isEmpty) return _songs;
    final q = _query.toLowerCase();
    return _songs
        .where((s) =>
            s.title.toLowerCase().contains(q) ||
            s.artist.toLowerCase().contains(q))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSongs() async {
    setState(() => _isLoading = true);
    final songs =
        await PlaylistRepository().getSongsFromPlaylist(widget.playlist.id!);
    if (!mounted) return;
    setState(() {
      _songs = songs;
      _isLoading = false;
    });
  }

  // ✅ NUEVO: reordenar arrastrando + persistir en BD
  void _onReorder(int oldIndex, int newIndex) {
    // Con búsqueda o selección activa los índices no corresponden
    // a la lista completa — no reordenar
    if (_query.isNotEmpty || _selectionMode) return;

    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final Song item = _songs.removeAt(oldIndex);
      _songs.insert(newIndex, item);
    });

    // Guarda el orden nuevo — sobrevive al cerrar la app
    PlaylistRepository().updateSongsOrder(
      widget.playlist.id!,
      _songs.map((s) => s.id!).toList(),
    );
  }

  // ✅ NUEVO: reproducir la playlist en orden aleatorio
  void _playShuffled() {
    if (_songs.isEmpty) return;
    final shuffled = List<Song>.from(_songs)..shuffle();
    Provider.of<AudioHandler>(context, listen: false).loadPlaylist(shuffled);
  }

  // ✅ NUEVO: diálogo de progreso compartido (extraer, leer años, etc.)
  void _showProgressDialog(ValueNotifier<List<int>> progress, String label) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        content: ValueListenableBuilder<List<int>>(
          valueListenable: progress,
          builder: (_, v, __) {
            final done = v[0];
            final total = v[1];
            final pct = total > 0 ? (done / total * 100).round() : 0;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 56,
                  height: 56,
                  child: CircularProgressIndicator(
                    value: total > 0 ? done / total : null,
                    color: const Color(0xFF1DB954),
                    backgroundColor: Colors.white12,
                    strokeWidth: 5,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '$label $pct%',
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  '$done de $total',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ✅ NUEVO: menú de ordenamiento
  Future<void> _showSortOptions() async {
    Widget option(IconData icon, String label, String value) => ListTile(
          leading: Icon(icon, color: const Color(0xFF1DB954), size: 22),
          title: Text(label, style: const TextStyle(color: Colors.white)),
          onTap: () => Navigator.pop(context, value),
        );

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF282828),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Ordenar canciones por',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              option(Icons.shuffle, 'Aleatorio', 'random'),
              option(Icons.sort_by_alpha, 'Nombre de la canción (A-Z)', 'title'),
              option(Icons.person, 'Nombre del artista (A-Z)', 'artist'),
              option(Icons.album, 'Nombre del álbum (A-Z)', 'album'),
              option(Icons.calendar_today, 'Año', 'year'),
              option(Icons.timer, 'Duración', 'duration'),
              option(Icons.schedule, 'Hora en que se agregó', 'date_added'),
              option(Icons.equalizer, 'Reproducciones (más escuchadas)', 'play_count'),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );

    if (choice != null) await _applySort(choice);
  }

  // ✅ NUEVO: aplica el orden elegido y lo persiste en la BD
  Future<void> _applySort(String mode) async {
    var sorted = List<Song>.from(_songs);

    switch (mode) {
      case 'random':
        sorted.shuffle();
        break;
      case 'title':
        sorted.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case 'artist':
        sorted.sort((a, b) {
          final c = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
          return c != 0
              ? c
              : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        break;
      case 'album':
        sorted.sort((a, b) {
          final c = a.album.toLowerCase().compareTo(b.album.toLowerCase());
          return c != 0
              ? c
              : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        break;
      case 'duration':
        sorted.sort((a, b) => a.duration.compareTo(b.duration));
        break;
      case 'year':
        // Canciones registradas antes de la columna year quedaron en 0:
        // leemos su año de los metadatos una sola vez
        await _backfillYearsIfNeeded();
        if (!mounted) return;
        sorted = await PlaylistRepository()
            .getSongsFromPlaylist(widget.playlist.id!);
        sorted.sort((a, b) {
          final ya = a.year == 0 ? 9999 : a.year; // desconocidas al final
          final yb = b.year == 0 ? 9999 : b.year;
          return ya.compareTo(yb);
        });
        break;
      case 'date_added':
        // Más recientes primero; sin fecha (registros viejos) al final
        sorted.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
        break;
      case 'play_count':
        sorted.sort((a, b) => b.playCount.compareTo(a.playCount));
        break;
    }

    if (!mounted) return;
    setState(() => _songs = sorted);
    await PlaylistRepository().updateSongsOrder(
      widget.playlist.id!,
      sorted.map((s) => s.id!).toList(),
    );
  }

  Future<void> _backfillYearsIfNeeded() async {
    final missing = _songs.where((s) => s.year == 0).toList();
    if (missing.isEmpty) return;

    final progress = ValueNotifier<List<int>>([0, missing.length]);
    _showProgressDialog(progress, 'Leyendo año de las canciones…');
    try {
      await StorageManager().backfillYears(
        missing,
        onProgress: (done, total) => progress.value = [done, total],
      );
    } finally {
      if (mounted) Navigator.of(context).pop();
    }
  }

  // ✅ NUEVO: modo selección múltiple
  void _toggleSelectionMode() {
    setState(() {
      _selectionMode = !_selectionMode;
      _selectedIds.clear();
    });
  }

  void _toggleSelected(Song song) {
    setState(() {
      if (_selectedIds.contains(song.id)) {
        _selectedIds.remove(song.id);
      } else {
        _selectedIds.add(song.id!);
      }
    });
  }

  // Quitar las canciones seleccionadas de esta playlist
  Future<void> _removeSelected() async {
    final count = _selectedIds.length;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title: const Text('¿Quitar de la playlist?',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'Se quitarán $count ${count == 1 ? "canción" : "canciones"} de "${widget.playlist.name}".\nSeguirán en tu librería.',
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
            child: const Text('Quitar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    for (final id in _selectedIds) {
      await PlaylistRepository()
          .removeSongFromPlaylist(widget.playlist.id!, id);
    }
    _toggleSelectionMode();
    await _loadSongs();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '$count ${count == 1 ? "canción quitada" : "canciones quitadas"}'),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // Añadir las canciones seleccionadas a otra playlist
  Future<void> _addSelectedToOtherPlaylist() async {
    final all = await PlaylistRepository().getAllPlaylists();
    final others = all.where((p) => p.id != widget.playlist.id).toList();
    if (!mounted) return;

    if (others.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No hay otras playlists. Crea una en Biblioteca.'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }

    final target = await showDialog<Playlist>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title: const Text('Añadir a otra playlist',
            style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: 300,
          height: 300,
          child: ListView.builder(
            itemCount: others.length,
            itemBuilder: (ctx, i) => ListTile(
              leading: const Icon(Icons.queue_music, color: Colors.white54),
              title: Text(others[i].name,
                  style: const TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(ctx, others[i]),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );

    if (target == null) return;

    final count = _selectedIds.length;
    for (final id in _selectedIds) {
      await PlaylistRepository().addSongToPlaylist(target.id!, id);
    }
    _toggleSelectionMode();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '$count ${count == 1 ? "canción añadida" : "canciones añadidas"} a "${target.name}"'),
          backgroundColor: const Color(0xFF1DB954),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // Barra inferior con acciones del modo selección
  Widget _buildSelectionBar() {
    final hasSelection = _selectedIds.isNotEmpty;
    return Container(
      color: const Color(0xFF181818),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Text(
            '${_selectedIds.length} sel.',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: hasSelection ? _removeSelected : null,
            icon: Icon(Icons.delete_outline,
                color: hasSelection ? Colors.redAccent : Colors.grey, size: 18),
            label: Text('Borrar',
                style: TextStyle(
                    color: hasSelection ? Colors.redAccent : Colors.grey,
                    fontSize: 12)),
          ),
          TextButton.icon(
            onPressed: hasSelection ? _addSelectedToOtherPlaylist : null,
            icon: Icon(Icons.playlist_add,
                color: hasSelection ? Colors.white : Colors.grey, size: 18),
            label: Text('A otra playlist',
                style: TextStyle(
                    color: hasSelection ? Colors.white : Colors.grey,
                    fontSize: 12)),
          ),
        ],
      ),
    );
  }

  // ✅ NUEVO: vaciar la playlist completa (las canciones siguen en la librería)
  Future<void> _clearAllSongs() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF282828),
        title: const Text('¿Eliminar todas las canciones?',
            style: TextStyle(color: Colors.white)),
        content: Text(
          'Se quitarán las ${_songs.length} canciones de "${widget.playlist.name}".\nSeguirán disponibles en tu librería.',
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
            child: const Text('Eliminar todas'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await PlaylistRepository().clearPlaylist(widget.playlist.id!);
      await _loadSongs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Playlist "${widget.playlist.name}" vaciada'),
            backgroundColor: Colors.redAccent,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  // ✅ NUEVO: elegir la fuente de las canciones a agregar
  Future<void> _showAddOptions() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF282828),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Agregar canciones',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ListTile(
              leading:
                  const Icon(Icons.library_music, color: Color(0xFF1DB954)),
              title: const Text('Desde tu librería',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text('Canciones ya agregadas en Inicio',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              onTap: () {
                Navigator.pop(ctx);
                _addSongsToPlaylist();
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_open, color: Color(0xFF1DB954)),
              title: const Text('Desde las carpetas del teléfono',
                  style: TextStyle(color: Colors.white)),
              subtitle: const Text(
                  'Busca archivos de música en tu smartphone',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
              onTap: () {
                Navigator.pop(ctx);
                _addFromDevice();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ✅ NUEVO: buscar canciones en el teléfono y agregarlas a la playlist
  // (también quedan registradas en la librería de Inicio)
  Future<void> _addFromDevice() async {
    // Progreso [hechas, total] — alimenta el diálogo de porcentaje
    final progress = ValueNotifier<List<int>>(const [0, 0]);
    bool dialogShown = false;

    final picked = await StorageManager().pickSongsFromDevice(
      onProgress: (done, total) {
        progress.value = [done, total];
        // El diálogo aparece recién cuando el picker devolvió archivos
        if (!dialogShown && mounted) {
          dialogShown = true;
          _showProgressDialog(progress, 'Extrayendo canciones…');
        }
      },
    );

    // Cierra el diálogo de progreso si se mostró
    if (dialogShown && mounted) Navigator.of(context).pop();
    if (!mounted) return;

    if (picked.isEmpty) return; // canceló o nada válido

    for (final song in picked) {
      await PlaylistRepository()
          .addSongToPlaylist(widget.playlist.id!, song.id!);
    }
    await _loadSongs();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${picked.length} ${picked.length == 1 ? "canción agregada" : "canciones agregadas"} a "${widget.playlist.name}"'),
          backgroundColor: const Color(0xFF1DB954),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _addSongsToPlaylist() async {
    final allSongs = await SongRepository().getAllSongs();
    if (!mounted) return;

    if (allSongs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:
            Text('Tu librería está vacía. Agrega canciones en Inicio primero.'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }

    final existingIds = _songs.map((s) => s.id).toSet();
    final selected = <int>{};

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF282828),
          title: const Text('Agregar canciones',
              style: TextStyle(color: Colors.white)),
          content: SizedBox(
            width: double.maxFinite,
            height: 400,
            child: ListView.builder(
              itemCount: allSongs.length,
              itemBuilder: (ctx, i) {
                final song = allSongs[i];
                final alreadyIn = existingIds.contains(song.id);
                final checked = selected.contains(song.id);

                return CheckboxListTile(
                  value: alreadyIn || checked,
                  onChanged: alreadyIn
                      ? null
                      : (v) {
                          setDialogState(() {
                            if (v == true) {
                              selected.add(song.id!);
                            } else {
                              selected.remove(song.id);
                            }
                          });
                        },
                  activeColor: const Color(0xFF1DB954),
                  checkColor: Colors.black,
                  title: Text(
                    song.title,
                    style: TextStyle(
                        color: alreadyIn ? Colors.grey : Colors.white,
                        fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    alreadyIn ? 'Ya está en la playlist' : song.artist,
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child:
                  const Text('Cancelar', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1DB954)),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'Agregar (${selected.length})',
                style: const TextStyle(color: Colors.black),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && selected.isNotEmpty) {
      for (final id in selected) {
        await PlaylistRepository().addSongToPlaylist(widget.playlist.id!, id);
      }
      _loadSongs();
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioHandler = Provider.of<AudioHandler>(context);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  // ── CABECERA ────────────────────────────────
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
                      padding: const EdgeInsets.fromLTRB(8, 8, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back,
                                color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(left: 12),
                            child: Text('PLAYLIST',
                                style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    letterSpacing: 2)),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(
                              widget.playlist.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Wrap(
                              spacing: 12,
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
                                // ✅ NUEVO: reproducción aleatoria
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF282828),
                                    shape: const CircleBorder(),
                                    padding: const EdgeInsets.all(12),
                                  ),
                                  onPressed:
                                      _songs.isNotEmpty ? _playShuffled : null,
                                  child: const Icon(Icons.shuffle,
                                      color: Colors.white, size: 24),
                                ),
                                Text(
                                  '${_songs.length} canciones',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _showAddOptions, // ✅ menú: librería o teléfono
                                  icon: const Icon(Icons.playlist_add,
                                      color: Colors.white, size: 18),
                                  label: const Text('Agregar',
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 12)),
                                  style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                          color: Colors.white54)),
                                ),
                                // ✅ NUEVO: ordenar canciones
                                if (_songs.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: _showSortOptions,
                                    icon: const Icon(Icons.sort,
                                        color: Colors.white, size: 18),
                                    label: const Text('Ordenar',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: Colors.white54)),
                                  ),
                                // ✅ NUEVO: seleccionar varias canciones
                                if (_songs.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: _toggleSelectionMode,
                                    icon: Icon(
                                        _selectionMode
                                            ? Icons.close
                                            : Icons.check_box_outlined,
                                        color: Colors.white,
                                        size: 18),
                                    label: Text(
                                        _selectionMode
                                            ? 'Cancelar selección'
                                            : 'Seleccionar',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: Colors.white54)),
                                  ),
                                // ✅ NUEVO: vaciar la playlist de una vez
                                if (_songs.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: _clearAllSongs,
                                    icon: const Icon(Icons.delete_sweep,
                                        color: Colors.redAccent, size: 18),
                                    label: const Text(
                                        'Eliminar todas las canciones',
                                        style: TextStyle(
                                            color: Colors.redAccent,
                                            fontSize: 12)),
                                    style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: Colors.redAccent)),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── BUSCADOR ────────────────────────────────
                  if (_songs.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 12.0),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (q) =>
                              setState(() => _query = q.trim()),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Buscar por título o artista...',
                            hintStyle: const TextStyle(color: Colors.grey),
                            prefixIcon:
                                const Icon(Icons.search, color: Colors.grey),
                            suffixIcon: _query.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.close,
                                        color: Colors.grey),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _query = '');
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: Colors.white10,
                            contentPadding: EdgeInsets.zero,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(50.0),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                    ),

                  // ── LISTA ───────────────────────────────────
                  if (_isLoading)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child:
                            CircularProgressIndicator(color: Color(0xFF1DB954)),
                      ),
                    )
                  else if (_songs.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Playlist vacía.\nToca "Agregar" para elegir canciones de tu librería.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    )
                  else if (_visibleSongs.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text(
                          'Sin resultados para "$_query"',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.only(bottom: 12),
                      // ✅ NUEVO: lista reordenable (igual que en Windows)
                      sliver: SliverReorderableList(
                        itemCount: _visibleSongs.length,
                        onReorder: _onReorder,
                        proxyDecorator: (child, index, animation) {
                          return Material(
                            elevation: 10,
                            color: Colors.transparent,
                            child:
                                Container(color: Colors.white10, child: child),
                          );
                        },
                        itemBuilder: (context, index) {
                          final song = _visibleSongs[index];
                          final isPlaying =
                              audioHandler.currentSong?.filePath ==
                                  song.filePath;

                          // ✅ NUEVO: modo selección — checkbox por canción
                          if (_selectionMode) {
                            final selected = _selectedIds.contains(song.id);
                            return ListTile(
                              key: ValueKey('sel_${song.id}'),
                              onTap: () => _toggleSelected(song),
                              leading: Checkbox(
                                value: selected,
                                onChanged: (_) => _toggleSelected(song),
                                activeColor: const Color(0xFF1DB954),
                                checkColor: Colors.black,
                                side: const BorderSide(color: Colors.grey),
                              ),
                              title: Text(
                                song.title,
                                style: TextStyle(
                                  color: selected
                                      ? const Color(0xFF1DB954)
                                      : Colors.white,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                song.artist,
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }

                          // ✅ Con búsqueda activa no se puede reordenar
                          // (los índices no corresponden a la lista completa)
                          final canReorder = _query.isEmpty;

                          // ✅ Mantener presionado = arrastrar para reordenar
                          return ReorderableDelayedDragStartListener(
                            key: ValueKey(song.filePath),
                            index: index,
                            enabled: canReorder,
                            // ✅ Swipe a la izquierda = quitar de la playlist
                            child: Dismissible(
                              key: ValueKey('dismiss_${song.id}'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.redAccent,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                child: const Icon(Icons.playlist_remove,
                                    color: Colors.white),
                              ),
                              confirmDismiss: (_) async {
                                return await showDialog<bool>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        backgroundColor:
                                            const Color(0xFF282828),
                                        title: const Text(
                                            '¿Quitar de la playlist?',
                                            style:
                                                TextStyle(color: Colors.white)),
                                        content: Text(
                                          '"${song.title}" seguirá en tu librería.',
                                          style: const TextStyle(
                                              color: Colors.white70),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(ctx, false),
                                            child: const Text('Cancelar',
                                                style: TextStyle(
                                                    color: Colors.grey)),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    Colors.redAccent),
                                            onPressed: () =>
                                                Navigator.pop(ctx, true),
                                            child: const Text('Quitar'),
                                          ),
                                        ],
                                      ),
                                    ) ??
                                    false;
                              },
                              onDismissed: (_) async {
                                await PlaylistRepository()
                                    .removeSongFromPlaylist(
                                        widget.playlist.id!, song.id!);
                                setState(() => _songs.remove(song));
                              },
                              child: SongTile(
                                song: song,
                                index: index,
                                isPlaying: isPlaying,
                                showDragHandle: canReorder,
                                onDeleted: _loadSongs,
                                onTap: () {
                                  // Reproduce la playlist completa desde
                                  // esta canción (aunque esté filtrada)
                                  final fullIndex = _songs
                                      .indexWhere((s) => s.id == song.id);
                                  audioHandler.loadPlaylist(_songs,
                                      initialIndex:
                                          fullIndex != -1 ? fullIndex : 0);
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            // ✅ NUEVO: acciones de selección múltiple
            if (_selectionMode) _buildSelectionBar(),
            const MiniPlayerBar(),
          ],
        ),
      ),
    );
  }
}
