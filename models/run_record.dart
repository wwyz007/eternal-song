import 'dart:convert';

/// 跑步记录模型（V1：轨迹点 + 数据统计 + 关联歌曲）
class RunRecord {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final int durationMs;        // 时长（毫秒）
  final double distanceMeters; // 距离（米）
  final int avgPaceSecPerKm;   // 平均配速（秒/公里）
  final List<TrackPoint> track; // 轨迹点
  final String? songId;        // 关联歌曲ID（跑步时播放的歌）
  final String? songTitle;     // 关联歌曲名（冗余存储，便于海报展示）
  final String? posterPath;    // 生成的轨迹海报路径

  const RunRecord({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.durationMs,
    required this.distanceMeters,
    required this.avgPaceSecPerKm,
    required this.track,
    this.songId,
    this.songTitle,
    this.posterPath,
  });

  double get distanceKm => distanceMeters / 1000;

  String get formattedDuration {
    final minutes = durationMs ~/ 60000;
    final seconds = (durationMs % 60000) ~/ 1000;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String get formattedPace {
    if (avgPaceSecPerKm <= 0) return '--:--';
    final m = avgPaceSecPerKm ~/ 60;
    final s = avgPaceSecPerKm % 60;
    return "$m'${s.toString().padLeft(2, '0')}\"";
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'durationMs': durationMs,
        'distanceMeters': distanceMeters,
        'avgPaceSecPerKm': avgPaceSecPerKm,
        'track': jsonEncode(track.map((p) => p.toMap()).toList()),
        'songId': songId,
        'songTitle': songTitle,
        'posterPath': posterPath,
      };

  factory RunRecord.fromMap(Map<String, dynamic> map) {
    final List<dynamic> raw =
        map['track'] is String ? jsonDecode(map['track'] as String) : (map['track'] as List? ?? []);
    return RunRecord(
      id: map['id'] as String,
      startTime: DateTime.parse(map['startTime'] as String),
      endTime: DateTime.parse(map['endTime'] as String),
      durationMs: map['durationMs'] as int,
      distanceMeters: (map['distanceMeters'] as num).toDouble(),
      avgPaceSecPerKm: map['avgPaceSecPerKm'] as int,
      track: raw.map((e) => TrackPoint.fromMap(e as Map<String, dynamic>)).toList(),
      songId: map['songId'] as String?,
      songTitle: map['songTitle'] as String?,
      posterPath: map['posterPath'] as String?,
    );
  }
}

/// 单个 GPS 轨迹点
class TrackPoint {
  final double latitude;
  final double longitude;
  final DateTime time;

  const TrackPoint({
    required this.latitude,
    required this.longitude,
    required this.time,
  });

  Map<String, dynamic> toMap() => {
        'latitude': latitude,
        'longitude': longitude,
        'time': time.toIso8601String(),
      };

  factory TrackPoint.fromMap(Map<String, dynamic> map) => TrackPoint(
        latitude: (map['latitude'] as num).toDouble(),
        longitude: (map['longitude'] as num).toDouble(),
        time: DateTime.parse(map['time'] as String),
      );
}
