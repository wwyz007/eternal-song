import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import '../models/song.dart';

/// 音频播放服务（单例）
/// 封装 just_audio，支持播放/暂停/切歌/进度/循环模式/后台播放。
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _player = AudioPlayer();
  final List<Song> _queue = [];
  int _currentIndex = -1;

  AudioPlayer get rawPlayer => _player;
  List<Song> get queue => List.unmodifiable(_queue);
  Song? get currentSong =>
      _currentIndex >= 0 && _currentIndex < _queue.length ? _queue[_currentIndex] : null;
  int get currentIndex => _currentIndex;

  /// 初始化音频会话（后台播放、与其他App混音策略）
  Future<void> init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  }

  /// 设置播放队列并从指定位置开始播放
  Future<void> setQueue(List<Song> songs, {int startIndex = 0}) async {
    _queue
      ..clear()
      ..addAll(songs);
    _currentIndex = startIndex;
    if (_queue.isEmpty) return;
    await _playCurrent();
  }

  Future<void> _playCurrent() async {
    final song = currentSong;
    if (song == null) return;
    try {
      if (song.isOnline) {
        // V2：在线曲库用 UrlAudioSource
        await _player.setUrl(song.path);
      } else {
        await _player.setFilePath(song.path);
      }
      await _player.play();
    } catch (_) {
      // 文件损坏或路径失效时跳到下一首
      await next();
    }
  }

  Future<void> play() => _player.play();
  Future<void> pause() => _player.pause();
  Future<void> stop() => _player.stop();

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    _currentIndex = (_currentIndex + 1) % _queue.length;
    await _playCurrent();
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    _currentIndex = (_currentIndex - 1 + _queue.length) % _queue.length;
    await _playCurrent();
  }

  Future<void> seekTo(Duration position) => _player.seek(position);

  /// 设置循环模式：off / all / one
  Future<void> setLoopMode(LoopMode mode) => _player.setLoopMode(mode);

  Future<void> setShuffle(bool enabled) =>
      _player.setShuffleModeEnabled(enabled);

  Future<void> dispose() => _player.dispose();
}
