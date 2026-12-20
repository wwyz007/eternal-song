import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/music_provider.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../models/run_record.dart';
import 'run_result_screen.dart';

/// 跑步页：一键开跑 + 实时数据 + 音乐控制
class RunningScreen extends StatefulWidget {
  const RunningScreen({super.key});

  @override
  State<RunningScreen> createState() => _RunningScreenState();
}

class _RunningScreenState extends State<RunningScreen> {
  final LocationService _location = LocationService();
  StreamSubscription<List<TrackPoint>>? _trackSub;
  Timer? _timer;
  bool _isRunning = false;
  int _elapsedMs = 0;
  double _distance = 0;
  List<TrackPoint> _track = [];

  @override
  void dispose() {
    _timer?.cancel();
    _trackSub?.cancel();
    _location.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final ok = await _location.start();
    if (!ok) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('定位权限未开启，无法记录轨迹')),
        );
      }
      return;
    }
    _trackSub = _location.trackStream.listen((points) {
      if (mounted) {
        setState(() {
          _track = points;
          _distance = _location.distanceMeters;
        });
      }
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedMs += 1000);
    });
    setState(() => _isRunning = true);
  }

  Future<void> _stop() async {
    _timer?.cancel();
    _trackSub?.cancel();
    _location.stop();
    final provider = context.read<MusicProvider>();
    final song = provider.audio.currentSong;
    final record = _location.buildRecord(
      songId: song?.id,
      songTitle: song?.title,
    );
    await provider.saveRun(record);
    if (mounted) {
      setState(() => _isRunning = false);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => RunResultScreen(record: record),
        ),
      );
    }
  }

  String get _formattedTime {
    final m = _elapsedMs ~/ 60000;
    final s = (_elapsedMs % 60000) ~/ 1000;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get _formattedPace {
    if (_distance <= 0) return '--:--';
    final pace = (_elapsedMs / 60000 / (_distance / 1000) * 60).round();
    return "${pace ~/ 60}'${(pace % 60).toString().padLeft(2, '0')}\"";
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final song = provider.audio.currentSong;
    final playing = provider.audio.rawPlayer.playing;

    return Scaffold(
      appBar: AppBar(title: const Text('跑步模式')),
      body: Container(
        color: AppTheme.background,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '奔跑不止，歌亦永恒',
              style: TextStyle(
                color: AppTheme.accent,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),
            // 实时数据
            _buildStat('距离', '${(_distance / 1000).toStringAsFixed(2)}', 'km'),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildSmallStat('时长', _formattedTime),
                _buildSmallStat('配速', _formattedPace),
              ],
            ),
            const SizedBox(height: 40),
            // 轨迹点提示
            Text(
              _isRunning ? '已记录 ${_track.length} 个轨迹点' : '开始跑步后自动记录轨迹',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 24),
            // 正在播放的音乐
            if (song != null)
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.accent,
                    child: Icon(Icons.music_note, color: Colors.white),
                  ),
                  title: Text(song.title, maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  subtitle: Text(song.artist),
                  trailing: IconButton(
                    icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                    onPressed: () => provider.togglePlay(),
                  ),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 32),
                child: Text('去"发现"页选一首歌，边跑边听',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textSecondary)),
              ),
            const SizedBox(height: 40),
            // 开始/结束按钮
            GestureDetector(
              onTap: _isRunning ? _stop : _start,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isRunning ? Colors.red : AppTheme.accent,
                ),
                child: Center(
                  child: Text(
                    _isRunning ? '结束' : '开始\n跑步',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, String unit) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(value,
                style: const TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                )),
            const SizedBox(width: 6),
            Text(unit, style: const TextStyle(color: AppTheme.textSecondary)),
          ],
        ),
      ],
    );
  }

  Widget _buildSmallStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            )),
      ],
    );
  }
}
