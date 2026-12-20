import 'package:flutter/foundation.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../models/run_record.dart';
import '../services/local_music_service.dart';
import '../services/audio_service.dart';
import '../services/db_service.dart';

/// 全局音乐状态管理（Provider）
class MusicProvider with ChangeNotifier {
  final LocalMusicService _localService = LocalMusicService();
  final AudioService _audio = AudioService();
  final DbService _db = DbService();

  List<Song> _songs = [];
  List<Song> _favorites = [];
  List<Playlist> _playlists = [];
  List<Song> _recent = [];
  List<RunRecord> _runs = [];
  bool _isLoading = false;
  String _searchKeyword = '';

  List<Song> get songs => _songs;
  List<Song> get favorites => _favorites;
  List<Playlist> get playlists => _playlists;
  List<Song> get recent => _recent;
  List<RunRecord> get runs => _runs;
  bool get isLoading => _isLoading;
  AudioService get audio => _audio;

  List<Song> get searchResults {
    if (_searchKeyword.trim().isEmpty) return _songs;
    final kw = _searchKeyword.toLowerCase();
    return _songs
        .where((s) =>
            s.title.toLowerCase().contains(kw) ||
            s.artist.toLowerCase().contains(kw) ||
            s.album.toLowerCase().contains(kw))
        .toList();
  }

  /// 初始化：加载数据库 + 初始化音频会话
  Future<void> init() async {
    await _audio.init();
    await loadFromDb();
  }

  Future<void> loadFromDb() async {
    _isLoading = true;
    notifyListeners();
    try {
      _songs = await _db.allSongs();
      _playlists = await _db.allPlaylists();
      _runs = await _db.allRuns();
      final favMatches = _playlists.where((p) => p.id == 'favorites').toList();
      final favPlaylist = favMatches.isEmpty ? null : favMatches.first;
      _favorites = favPlaylist == null
          ? []
          : _songs.where((s) => favPlaylist.songIds.contains(s.id)).toList();
      final recentIds = await _db.recentSongIds();
      _recent = recentIds
          .map((id) => _songs.where((s) => s.id == id))
          .where((matches) => matches.isNotEmpty)
          .map((matches) => matches.first)
          .toList();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 扫描并导入本地音乐
  Future<int> scanLocalMusic() async {
    _isLoading = true;
    notifyListeners();
    try {
      final found = await _localService.scanLocalSongs();
      for (final song in found) {
        await _db.upsertSong(song);
      }
      await loadFromDb();
      return found.length;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchKeyword(String kw) {
    _searchKeyword = kw;
    notifyListeners();
  }

  /// 播放指定列表
  Future<void> playList(List<Song> songs, {int startIndex = 0}) async {
    if (songs.isEmpty) return;
    await _audio.setQueue(songs, startIndex: startIndex);
    await _db.addHistory(songs[startIndex].id);
    notifyListeners();
  }

  Future<void> togglePlay() async {
    await _audio.togglePlayPause();
    notifyListeners();
  }

  Future<void> next() async {
    await _audio.next();
    final song = _audio.currentSong;
    if (song != null) await _db.addHistory(song.id);
    notifyListeners();
  }

  Future<void> previous() async {
    await _audio.previous();
    notifyListeners();
  }

  /// 收藏/取消收藏
  Future<void> toggleFavorite(Song song) async {
    final favMatches = _playlists.where((p) => p.id == 'favorites').toList();
    if (favMatches.isEmpty) return;
    final fav = favMatches.first;
    final ids = List<String>.from(fav.songIds);
    if (ids.contains(song.id)) {
      ids.remove(song.id);
    } else {
      ids.add(song.id);
    }
    await _db.savePlaylist(fav.copyWith(songIds: ids));
    await loadFromDb();
  }

  bool isFavorite(String songId) => _favorites.any((s) => s.id == songId);

  /// 创建歌单
  Future<void> createPlaylist(String name) async {
    final playlist = Playlist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      songIds: const [],
    );
    await _db.savePlaylist(playlist);
    await loadFromDb();
  }

  /// 向歌单添加歌曲
  Future<void> addSongToPlaylist(String playlistId, String songId) async {
    final pl = await _db.getPlaylist(playlistId);
    if (pl == null) return;
    final ids = List<String>.from(pl.songIds);
    if (!ids.contains(songId)) ids.add(songId);
    await _db.savePlaylist(pl.copyWith(songIds: ids));
    await loadFromDb();
  }

  /// 删除自建歌单
  Future<void> deletePlaylist(String id) async {
    await _db.deletePlaylist(id);
    await loadFromDb();
  }

  /// 保存跑步记录
  Future<void> saveRun(RunRecord record) async {
    await _db.saveRun(record);
    await loadFromDb();
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }
}
