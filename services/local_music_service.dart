import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import '../models/song.dart';

/// 本地音乐扫描服务
/// V1 音源主体：扫描手机存储中的音频文件（mp3/m4a/wav/flac/ogg/aac）。
class LocalMusicService {
  static const List<String> _audioExts = [
    '.mp3', '.m4a', '.wav', '.flac', '.ogg', '.aac', '.wma',
  ];

  /// 请求存储/媒体权限，返回是否授权成功
  Future<bool> requestPermission() async {
    // Android 13+ 用 READ_MEDIA_AUDIO，低版本用 READ_EXTERNAL_STORAGE
    if (Platform.isAndroid) {
      final mediaStatus = await Permission.audio.request();
      if (mediaStatus.isGranted) return true;
      final storageStatus = await Permission.storage.request();
      return storageStatus.isGranted;
    }
    return true;
  }

  /// 递归扫描常见音乐目录，返回歌曲列表
  /// 注意：Android 11+  scoped storage 限制，直接遍历根目录可能受限，
  /// 这里扫描公共 Music 目录与应用外部目录，覆盖大多数场景。
  Future<List<Song>> scanLocalSongs() async {
    final hasPermission = await requestPermission();
    if (!hasPermission) return [];

    final List<Song> songs = [];
    final List<Directory> roots = [];

    // 常见公共音乐目录
    final storage = await getExternalStorageDirectory();
    if (storage != null) {
      roots.add(storage);
      // /storage/emulated/0/Music
      final parent = storage.parent;
      if (parent.existsSync()) {
        final musicDir = Directory('${parent.path}/Music');
        if (musicDir.existsSync()) roots.add(musicDir);
      }
    }

    final Set<String> seen = {};
    for (final root in roots) {
      try {
        await _walk(root, songs, seen, depth: 0);
      } catch (_) {
        // 单个目录无权限时跳过，不影响整体扫描
      }
    }

    // 按歌名排序
    songs.sort((a, b) => a.title.compareTo(b.title));
    return songs;
  }

  Future<void> _walk(
    Directory dir,
    List<Song> songs,
    Set<String> seen, {
    required int depth,
  }) async {
    if (depth > 4) return; // 限制递归深度，避免扫描过深
    await for (final entity in dir.list(recursive: false)) {
      if (entity is File) {
        final ext = _extensionOf(entity.path).toLowerCase();
        if (_audioExts.contains(ext) && !seen.contains(entity.path)) {
          seen.add(entity.path);
          songs.add(_songFromFile(entity));
        }
      } else if (entity is Directory) {
        // 跳过隐藏目录与 Android 系统目录
        final name = entity.path.split(Platform.pathSeparator).last;
        if (name.startsWith('.') || name == 'Android') continue;
        await _walk(entity, songs, seen, depth: depth + 1);
      }
    }
  }

  Song _songFromFile(File file) {
    final name = file.path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    final base = dot > 0 ? name.substring(0, dot) : name;
    // 尝试解析 "歌手 - 歌名" 格式
    String title = base;
    String artist = '未知歌手';
    if (base.contains(' - ')) {
      final parts = base.split(' - ');
      artist = parts[0].trim();
      title = parts.sublist(1).join(' - ').trim();
    }
    return Song(
      id: file.path,
      title: title,
      artist: artist,
      album: '本地音乐',
      path: file.path,
      durationMs: 0, // 播放时由播放器解析填充
      source: 'local',
    );
  }

  String _extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    return dot >= 0 ? path.substring(dot) : '';
  }

  /// 在线曲库接口预留（V2）
  /// 授权方确定后，在此实现搜索/发现，返回 source='online' 的 Song。
  Future<List<Song>> searchOnline(String keyword) async {
    // TODO(V2): 对接有版权聚合音乐服务的搜索 API
    return [];
  }
}
