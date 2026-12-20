import 'dart:async';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/run_record.dart';

/// 跑步定位服务：负责权限、实时轨迹采集、距离/配速计算
class LocationService {
  StreamSubscription<Position>? _positionSub;
  final List<TrackPoint> _track = [];
  double _distanceMeters = 0;
  DateTime? _startTime;
  TrackPoint? _lastPoint;

  final _trackController = StreamController<List<TrackPoint>>.broadcast();
  Stream<List<TrackPoint>> get trackStream => _trackController.stream;

  List<TrackPoint> get track => List.unmodifiable(_track);
  double get distanceMeters => _distanceMeters;
  bool get isTracking => _positionSub != null;

  /// 请求定位权限（含后台定位说明）
  Future<bool> requestPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      await openAppSettings();
      return false;
    }
    if (permission == LocationPermission.denied) return false;

    // 后台定位（Android 10+ 需单独授权，用户可在设置中开启"始终允许"）
    if (permission == LocationPermission.always) {
      await Permission.locationAlways.request();
    }
    return true;
  }

  /// 开始记录轨迹
  Future<bool> start() async {
    final ok = await requestPermission();
    if (!ok) return false;

    _track.clear();
    _distanceMeters = 0;
    _lastPoint = null;
    _startTime = DateTime.now();

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // 每移动5米记录一次，省电且轨迹平滑
    );

    _positionSub = Geolocator.getPositionStream(locationSettings: settings)
        .listen(_onPosition);
    return true;
  }

  void _onPosition(Position pos) {
    final point = TrackPoint(
      latitude: pos.latitude,
      longitude: pos.longitude,
      time: DateTime.now(),
    );
    if (_lastPoint != null) {
      final d = _distanceBetween(_lastPoint!, point);
      // 过滤 GPS 漂移（单点超过 100 米视为异常）
      if (d > 0 && d < 100) {
        _distanceMeters += d;
      }
    }
    _lastPoint = point;
    _track.add(point);
    _trackController.add(List.unmodifiable(_track));
  }

  /// 生成跑步记录
  RunRecord buildRecord({String? songId, String? songTitle}) {
    final end = DateTime.now();
    final durationMs = _startTime != null ? end.difference(_startTime!).inMilliseconds : 0;
    final pace = _distanceMeters > 0
        ? (durationMs / 60000 / (_distanceMeters / 1000) * 60).round()
        : 0;
    return RunRecord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      startTime: _startTime ?? end,
      endTime: end,
      durationMs: durationMs,
      distanceMeters: _distanceMeters,
      avgPaceSecPerKm: pace,
      track: List.unmodifiable(_track),
      songId: songId,
      songTitle: songTitle,
    );
  }

  /// 停止记录
  void stop() {
    _positionSub?.cancel();
    _positionSub = null;
  }

  void dispose() {
    stop();
    _trackController.close();
  }

  /// 两点间距离（Haversine 公式，单位米）
  double _distanceBetween(TrackPoint a, TrackPoint b) {
    const earthRadius = 6371000.0;
    final dLat = _rad(b.latitude - a.latitude);
    final dLon = _rad(b.longitude - a.longitude);
    final lat1 = _rad(a.latitude);
    final lat2 = _rad(b.latitude);
    final h = math.pow(math.sin(dLat / 2), 2).toDouble() +
        math.cos(lat1) *
            math.cos(lat2) *
            math.pow(math.sin(dLon / 2), 2).toDouble();
    return 2 * earthRadius * math.asin(math.sqrt(h));
  }

  double _rad(double deg) => deg * math.pi / 180;
}
