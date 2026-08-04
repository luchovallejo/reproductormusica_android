import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import '../models/song_model.dart';
import '../repositories/song_repository.dart'; // ✅ NUEVO
import 'cover_art_helper.dart';

class AudioHandler extends ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();

  List<Song> _currentPlaylist = [];
  Song? _currentSong;
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  bool _isShuffle = false;
  LoopMode _loopMode = LoopMode.off;

  // ✅ NUEVO: control del contador de reproducciones
  bool _countedCurrentPlay = false;

  AudioPlayer get player => _audioPlayer;
  List<Song> get currentPlaylist => _currentPlaylist;
  Song? get currentSong => _currentSong;
  bool get isPlaying => _isPlaying;
  Duration get currentPosition => _currentPosition;
  Duration get totalDuration => _totalDuration;
  bool get isShuffle => _isShuffle;
  LoopMode get loopMode => _loopMode;

  AudioHandler() {
    _initStreams();
  }

  void _initStreams() {
    _audioPlayer.playingStream.listen((playing) {
      _isPlaying = playing;
      notifyListeners();
    });

    _audioPlayer.positionStream.listen((position) {
      _currentPosition = position;

      // ✅ NUEVO: cuenta la reproducción al pasar el umbral
      _maybeCountPlay(position);

      notifyListeners();
    });

    _audioPlayer.durationStream.listen((duration) {
      _totalDuration = duration ?? Duration.zero;
      notifyListeners();
    });

    _audioPlayer.currentIndexStream.listen((index) {
      if (index != null && index < _currentPlaylist.length) {
        _currentSong = _currentPlaylist[index];
        _countedCurrentPlay = false; // ✅ canción nueva → contador armado
        notifyListeners();
      }
    });

    _audioPlayer.playbackEventStream.listen(
      (_) {},
      onError: (Object e, StackTrace st) {
        print('🔴 Error de reproducción: $e');
      },
    );
  }

  // ✅ NUEVO: regla de conteo
  // - Canciones normales: cuenta a los 30 segundos
  // - Canciones de menos de 1 minuto: cuenta a la mitad
  // - Solo una vez por reproducción (hacer seek no re-cuenta)
  void _maybeCountPlay(Duration position) {
    if (_countedCurrentPlay || _currentSong == null) return;

    final totalSecs = _totalDuration.inSeconds;
    final threshold = (totalSecs > 0 && totalSecs < 60)
        ? Duration(seconds: totalSecs ~/ 2)
        : const Duration(seconds: 30);

    if (position >= threshold) {
      _countedCurrentPlay = true;
      // Fire-and-forget: no bloquea la reproducción
      SongRepository().incrementPlayCount(_currentSong!.filePath);
    }
  }

  Future<void> loadPlaylist(List<Song> songs, {int initialIndex = 0}) async {
    if (songs.isEmpty) return;

    try {
      final isSamePlaylist = _currentPlaylist.length == songs.length &&
          _currentPlaylist.isNotEmpty &&
          _currentPlaylist.first.filePath == songs.first.filePath;

      if (isSamePlaylist) {
        await _audioPlayer.seek(Duration.zero, index: initialIndex);
        await _audioPlayer.play();
        return;
      }

      await _audioPlayer.stop();
      _currentPlaylist = songs;
      _countedCurrentPlay = false; // ✅ playlist nueva → contador armado

      final audioSources = songs.map((song) {
        final cover = CoverArtHelper.getCoverFile(song.filePath);

        return AudioSource.uri(
          Uri.file(song.filePath),
          tag: MediaItem(
            id: song.filePath,
            title: song.title,
            artist: song.artist,
            album: song.album,
            artUri: cover != null ? Uri.file(cover.path) : null,
          ),
        );
      }).toList();

      final playlist = ConcatenatingAudioSource(children: audioSources);

      await _audioPlayer.setAudioSource(
        playlist,
        initialIndex: initialIndex,
        initialPosition: Duration.zero,
      );

      await _audioPlayer.play();
    } on PlayerException catch (e) {
      print('🔴 PlayerException: ${e.message} | Código: ${e.code}');
    } catch (e) {
      print('🔴 Error en loadPlaylist: $e');
    }
  }

  void play() => _audioPlayer.play();
  void pause() => _audioPlayer.pause();
  void seek(Duration position) => _audioPlayer.seek(position);
  void next() => _audioPlayer.seekToNext();
  void previous() => _audioPlayer.seekToPrevious();

  void setVolume(double volume) {
    _audioPlayer.setVolume(volume.clamp(0.0, 1.0));
    notifyListeners();
  }

  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    _audioPlayer.setShuffleModeEnabled(_isShuffle);
    if (_isShuffle) _audioPlayer.shuffle();
    notifyListeners();
  }

  void toggleRepeat() {
    if (_loopMode == LoopMode.off) {
      _loopMode = LoopMode.all;
    } else if (_loopMode == LoopMode.all) {
      _loopMode = LoopMode.one;
    } else {
      _loopMode = LoopMode.off;
    }
    _audioPlayer.setLoopMode(_loopMode);
    notifyListeners();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}
