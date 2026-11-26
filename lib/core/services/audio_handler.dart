import 'package:levi/core/l10n/app_strings.dart';
import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:levi/core/services/artwork_cache.dart';
import 'package:levi/core/services/equalizer_controller.dart';
import 'package:levi/data/local/app_database.dart';
import 'package:levi/data/models/song.dart';

class SleepTimerState {
  const SleepTimerState({this.endsAt, this.endOfTrack = false});
  final DateTime? endsAt;
  final bool endOfTrack;
  bool get active => endsAt != null || endOfTrack;
}

/// Single source of truth for playback. Runs inside audio_service's foreground service,
/// so playback survives leaving the UI, screen-off and removal from Recent Apps.
class AuroraAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  AuroraAudioHandler({required this.db, required this.prefs, required this.artwork}) {
    equalizerController =
        EqualizerController(prefs: prefs, equalizer: _equalizer, loudnessEffect: _loudness);
    _init();
  }

  final AppDatabase db;
  final SharedPreferences prefs;
  final ArtworkCache artwork;

  final AndroidEqualizer _equalizer = AndroidEqualizer();
  final AndroidLoudnessEnhancer _loudness = AndroidLoudnessEnhancer();
  late final EqualizerController equalizerController;
  late final AudioPlayer _player = AudioPlayer(
    handleInterruptions: false, // handled below so "pause on unplug" can be a setting
    audioPipeline: AudioPipeline(androidAudioEffects: [_loudness, _equalizer]),
  );

  ConcatenatingAudioSource _concat = ConcatenatingAudioSource(children: []);
  final List<Song> _songs = [];
  final List<MediaItem> _items = [];

  final _played = StreamController<int>.broadcast();
  final _errors = StreamController<String>.broadcast();
  final sleepState = BehaviorSubject<SleepTimerState>.seeded(const SleepTimerState());

  Timer? _sleepTicker;
  bool _counted = false;
  bool _nearEnd = false;
  bool _resumeAfterInterruption = false;
  bool _attached = false;
  int _errorStreak = 0;

  Stream<int> get playedStream => _played.stream;
  Stream<String> get errors => _errors.stream;
  Stream<Duration> get positionStream => _player.positionStream;
  Duration get position => _player.position;
  double get speed => _player.speed;
  List<Song> get songs => List.unmodifiable(_songs);
  int? get currentIndex => _player.currentIndex;

  // --------------------------------------------------------------------------
  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    session.interruptionEventStream.listen(_onInterruption);
    session.becomingNoisyEventStream.listen((_) {
      if (prefs.getBool('pauseOnUnplug') ?? true) pause();
    });
    _player.playbackEventStream.listen((e) => playbackState.add(_transform(e)), onError: _onError);
    _player.playingStream.listen((_) => playbackState.add(_transform(_player.playbackEvent)));
    _player.currentIndexStream.listen(_onIndex);
    _player.positionStream.listen(_onPosition);
    _player.processingStateStream.listen((s) {
      if (s == ProcessingState.ready) _errorStreak = 0;
      if (s == ProcessingState.completed) cancelSleepTimer();
    });
    Timer.periodic(const Duration(seconds: 5), (_) {
      if (_player.playing) _persist();
    });
  }

  void _onInterruption(AudioInterruptionEvent e) {
    if (e.begin) {
      switch (e.type) {
        case AudioInterruptionType.duck:
          _player.setVolume(0.4);
        case AudioInterruptionType.pause:
          _resumeAfterInterruption = _player.playing;
          if (_player.playing) pause();
        case AudioInterruptionType.unknown:
          _resumeAfterInterruption = false; // permanent focus loss
          if (_player.playing) pause();
      }
    } else {
      switch (e.type) {
        case AudioInterruptionType.duck:
          _player.setVolume(1.0);
        case AudioInterruptionType.pause:
          if (_resumeAfterInterruption) play();
          _resumeAfterInterruption = false;
        case AudioInterruptionType.unknown:
          break;
      }
    }
  }

  PlaybackState _transform(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {MediaAction.seek, MediaAction.seekForward, MediaAction.seekBackward},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
      repeatMode: const {
        LoopMode.off: AudioServiceRepeatMode.none,
        LoopMode.one: AudioServiceRepeatMode.one,
        LoopMode.all: AudioServiceRepeatMode.all,
      }[_player.loopMode]!,
      shuffleMode: _player.shuffleModeEnabled
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
    );
  }

  void _republish() => playbackState.add(_transform(_player.playbackEvent));

  void _onError(Object e, StackTrace st) {
    _errors.add('This file cannot be played and was skipped.'.tr);
    _errorStreak++;
    if (_errorStreak <= _songs.length && _player.hasNext) {
      _player.seekToNext().then((_) => _player.play());
    } else {
      _errorStreak = 0;
      _player.stop();
    }
  }

  void _onIndex(int? i) {
    if (i == null || i < 0 || i >= _items.length) return;
    mediaItem.add(_items[i]);
    _counted = false;
    if (sleepState.value.endOfTrack && _nearEnd) {
      cancelSleepTimer();
      pause(); // natural transition happened: stop at the start of the next track
    }
    _nearEnd = false;
    _persist();
    _ensureArt(i);
  }

  void _onPosition(Duration pos) {
    final i = _player.currentIndex;
    if (i == null || i >= _songs.length) return;
    final dur = _player.duration;
    _nearEnd = dur != null && dur > Duration.zero && dur - pos < const Duration(milliseconds: 1500);
    if (!_counted && _player.playing) {
      final total = dur ?? _songs[i].duration;
      final threshold =
          total < const Duration(seconds: 60) ? total * 0.5 : const Duration(seconds: 30);
      if (pos >= threshold) {
        _counted = true;
        final id = _songs[i].id;
        db.incrementPlay(id);
        _played.add(id);
      }
    }
  }

  Future<void> _ensureArt(int i) async {
    if (i >= _songs.length) return;
    final id = _songs[i].id;
    if (_items[i].artUri != null) return;
    final uri = await artwork.fileUri(id);
    if (uri == null) return;
    var changed = false;
    for (var k = 0; k < _items.length; k++) {
      if (_items[k].id == '$id' && _items[k].artUri == null) {
        _items[k] = _items[k].copyWith(artUri: uri);
        changed = true;
      }
    }
    if (!changed) return;
    queue.add(List.of(_items));
    final cur = _player.currentIndex;
    if (cur != null && cur < _items.length) mediaItem.add(_items[cur]);
  }

  // --------------------------------------------------------------------------
  MediaItem _itemFor(Song s) => MediaItem(
        id: '${s.id}',
        title: s.title,
        artist: s.artist,
        album: s.album,
        genre: s.genre,
        duration: s.duration,
        extras: {'songId': s.id},
      );

  AudioSource _sourceFor(Song s) => AudioSource.uri(Uri.parse(s.uri));

  Future<void> playSongs(List<Song> songs, int index,
      {bool shuffle = false, bool autoPlay = true, Duration? position}) async {
    if (songs.isEmpty) return;
    final start = index.clamp(0, songs.length - 1).toInt();
    _songs
      ..clear()
      ..addAll(songs);
    _items
      ..clear()
      ..addAll(songs.map(_itemFor));
    _concat = ConcatenatingAudioSource(children: songs.map(_sourceFor).toList());
    queue.add(List.of(_items));
    _errorStreak = 0;
    try {
      await _player.setAudioSource(_concat,
          initialIndex: start, initialPosition: position ?? Duration.zero);
      if (shuffle) {
        await _player.shuffle();
        await _player.setShuffleModeEnabled(true);
      }
      _republish();
      await _persistQueue();
      if (!_attached) {
        _attached = true;
        unawaited(equalizerController.attach());
      }
      if (autoPlay) unawaited(_player.play());
    } catch (e) {
      _errors.add('Could not start playback: this file may be corrupted.'.tr);
    }
  }

  Future<void> addToQueue(Song s) async {
    if (_songs.isEmpty) return playSongs([s], 0);
    _songs.add(s);
    _items.add(_itemFor(s));
    await _concat.add(_sourceFor(s));
    queue.add(List.of(_items));
    await _persistQueue();
  }

  Future<void> playNext(Song s) async {
    if (_songs.isEmpty) return playSongs([s], 0);
    final at = ((_player.currentIndex ?? -1) + 1).clamp(0, _songs.length).toInt();
    _songs.insert(at, s);
    _items.insert(at, _itemFor(s));
    await _concat.insert(at, _sourceFor(s));
    queue.add(List.of(_items));
    await _persistQueue();
  }

  @override
  Future<void> removeQueueItemAt(int index) async {
    if (index < 0 || index >= _songs.length) return;
    _songs.removeAt(index);
    _items.removeAt(index);
    await _concat.removeAt(index);
    queue.add(List.of(_items));
    if (_songs.isEmpty) {
      await clearQueue();
      return;
    }
    await _persistQueue();
  }

  Future<void> moveQueueItem(int from, int to) async {
    if (from == to || from < 0 || from >= _songs.length || to < 0 || to >= _songs.length) return;
    _songs.insert(to, _songs.removeAt(from));
    _items.insert(to, _items.removeAt(from));
    await _concat.move(from, to);
    queue.add(List.of(_items));
    await _persistQueue();
  }

  Future<void> clearQueue() async {
    await _player.stop();
    await _concat.clear();
    _songs.clear();
    _items.clear();
    queue.add(const []);
    mediaItem.add(null);
    await prefs.remove('q_ids');
    await prefs.remove('q_index');
    await prefs.remove('q_pos');
    await super.stop();
  }

  // ---- transport -----------------------------------------------------------
  @override
  Future<void> play() async {
    if (_songs.isEmpty) return;
    unawaited(_player.play());
  }

  @override
  Future<void> pause() async {
    await _player.pause();
    await _player.setVolume(1.0);
    await _persist();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (_player.hasNext) {
      await _player.seekToNext();
    } else if (_player.loopMode == LoopMode.off && _songs.isNotEmpty) {
      await _player.seek(Duration.zero, index: 0);
      await _player.pause();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_player.position > const Duration(seconds: 3) || !_player.hasPrevious) {
      await _player.seek(Duration.zero);
    } else {
      await _player.seekToPrevious();
    }
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _songs.length) return;
    await _player.seek(Duration.zero, index: index);
    unawaited(_player.play());
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    await _persist();
    await super.stop();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enable = shuffleMode != AudioServiceShuffleMode.none;
    if (enable) await _player.shuffle();
    await _player.setShuffleModeEnabled(enable);
    await prefs.setBool('q_shuffle', enable);
    _republish();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await _player.setLoopMode(switch (repeatMode) {
      AudioServiceRepeatMode.one => LoopMode.one,
      AudioServiceRepeatMode.all || AudioServiceRepeatMode.group => LoopMode.all,
      _ => LoopMode.off,
    });
    await prefs.setInt('q_repeat', _player.loopMode.index);
    _republish();
  }

  @override
  Future<void> setSpeed(double speed) async {
    await _player.setSpeed(speed);
    _republish();
  }

  // ---- sleep timer -----------------------------------------------------------
  void startSleepTimer(Duration d) {
    cancelSleepTimer();
    final end = DateTime.now().add(d);
    sleepState.add(SleepTimerState(endsAt: end));
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) async {
      final remaining = end.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        cancelSleepTimer();
        await pause();
      } else if (remaining.inSeconds < 6) {
        await _player.setVolume(remaining.inMilliseconds / 6000); // gentle fade-out
      }
    });
  }

  void sleepAtEndOfTrack() {
    cancelSleepTimer();
    sleepState.add(const SleepTimerState(endOfTrack: true));
  }

  void cancelSleepTimer() {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    if (sleepState.value.active) sleepState.add(const SleepTimerState());
    _player.setVolume(1.0);
  }

  // ---- persistence -------------------------------------------------------------
  Future<void> _persistQueue() =>
      prefs.setStringList('q_ids', _songs.map((s) => '${s.id}').toList());

  Future<void> _persist() async {
    final i = _player.currentIndex;
    if (i == null) return;
    await prefs.setInt('q_index', i);
    await prefs.setInt('q_pos', _player.position.inMilliseconds);
  }

  /// Rebuilds the last queue (paused) so the mini player shows the previous session.
  Future<void> restoreLastSession() async {
    final ids = (prefs.getStringList('q_ids') ?? const []).map(int.tryParse).whereType<int>().toList();
    if (ids.isEmpty) return;
    final songs = await db.songsByIds(ids);
    if (songs.isEmpty) return;
    final idx = (prefs.getInt('q_index') ?? 0).clamp(0, songs.length - 1).toInt();
    final pos = Duration(milliseconds: prefs.getInt('q_pos') ?? 0);
    await _player.setLoopMode(LoopMode.values[(prefs.getInt('q_repeat') ?? 0).clamp(0, 2).toInt()]);
    await playSongs(songs, idx, autoPlay: false, position: pos);
    if (prefs.getBool('q_shuffle') ?? false) {
      await _player.shuffle();
      await _player.setShuffleModeEnabled(true);
    }
    _republish();
  }
}
