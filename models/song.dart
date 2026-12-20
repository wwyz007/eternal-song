/// 歌曲数据模型
/// 字段同时兼容「本地音乐」与「在线曲库」（在线接口预留）。
class Song {
  final String id;          // 唯一标识：本地用文件路径，在线用曲库ID
  final String title;       // 歌名
  final String artist;      // 歌手
  final String album;       // 专辑
  final String path;        // 本地文件路径（在线歌曲为空）
  final int durationMs;     // 时长（毫秒）
  final String? coverPath;  // 封面本地路径
  final String? coverUrl;   // 封面网络地址（在线曲库预留）
  final String source;      // 来源：local / online

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.path,
    required this.durationMs,
    this.coverPath,
    this.coverUrl,
    this.source = 'local',
  });

  /// 是否来自在线曲库
  bool get isOnline => source == 'online';

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'artist': artist,
        'album': album,
        'path': path,
        'durationMs': durationMs,
        'coverPath': coverPath,
        'coverUrl': coverUrl,
        'source': source,
      };

  factory Song.fromMap(Map<String, dynamic> map) => Song(
        id: map['id'] as String,
        title: map['title'] as String,
        artist: map['artist'] as String,
        album: map['album'] as String,
        path: map['path'] as String,
        durationMs: map['durationMs'] as int,
        coverPath: map['coverPath'] as String?,
        coverUrl: map['coverUrl'] as String?,
        source: map['source'] as String? ?? 'local',
      );

  Song copyWith({String? source}) => Song(
        id: id,
        title: title,
        artist: artist,
        album: album,
        path: path,
        durationMs: durationMs,
        coverPath: coverPath,
        coverUrl: coverUrl,
        source: source ?? this.source,
      );

  @override
  String toString() => '$title - $artist';
}
