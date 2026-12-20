import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../models/run_record.dart';
import '../services/poster_service.dart';
import '../theme/app_theme.dart';
import '../providers/music_provider.dart';

/// 跑步结束页：数据总结 + 生成轨迹海报 + 分享
class RunResultScreen extends StatefulWidget {
  final RunRecord record;
  const RunResultScreen({super.key, required this.record});

  @override
  State<RunResultScreen> createState() => _RunResultScreenState();
}

class _RunResultScreenState extends State<RunResultScreen> {
  final PosterService _poster = PosterService();
  bool _generating = false;
  String? _posterPath;

  Future<void> _generatePoster() async {
    setState(() => _generating = true);
    try {
      final path = await _poster.generate(widget.record);
      setState(() => _posterPath = path);
      // 更新记录中的海报路径
      final updated = RunRecord(
        id: widget.record.id,
        startTime: widget.record.startTime,
        endTime: widget.record.endTime,
        durationMs: widget.record.durationMs,
        distanceMeters: widget.record.distanceMeters,
        avgPaceSecPerKm: widget.record.avgPaceSecPerKm,
        track: widget.record.track,
        songId: widget.record.songId,
        songTitle: widget.record.songTitle,
        posterPath: path,
      );
      await context.read<MusicProvider>().saveRun(updated);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('海报生成失败')),
        );
      }
    } finally {
      setState(() => _generating = false);
    }
  }

  void _share() {
    if (_posterPath == null) return;
    Share.shareXFiles(
      [XFile(_posterPath!)],
      text: '我在「永恒的歌」跑了 ${widget.record.distanceKm.toStringAsFixed(2)} km！奔跑不止，歌亦永恒。',
    );
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    return Scaffold(
      appBar: AppBar(
        title: const Text('跑步完成'),
        leading: IconButton(
          icon: const Icon(Icons.check),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text('奔跑不止，歌亦永恒',
                style: TextStyle(
                  color: AppTheme.accent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                )),
            const SizedBox(height: 32),
            Text(
              '${record.distanceKm.toStringAsFixed(2)}',
              style: const TextStyle(
                fontSize: 72,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            const Text('公里', style: TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _statBox('时长', record.formattedDuration),
                _statBox('配速', record.formattedPace),
                _statBox('轨迹点', '${record.track.length}'),
              ],
            ),
            const SizedBox(height: 16),
            if (record.songTitle != null)
              Text('♪ ${record.songTitle}',
                  style: const TextStyle(color: AppTheme.accent)),
            const SizedBox(height: 40),
            if (_posterPath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_posterPath!),
                  height: 260,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 24),
            _generating
                ? const CircularProgressIndicator()
                : ElevatedButton.icon(
                    onPressed: _generatePoster,
                    icon: const Icon(Icons.image),
                    label: Text(_posterPath == null ? '生成轨迹海报' : '重新生成海报'),
                  ),
            const SizedBox(height: 12),
            if (_posterPath != null)
              ElevatedButton.icon(
                onPressed: _share,
                icon: const Icon(Icons.share),
                label: const Text('分享到微信/抖音等'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              )),
        ],
      ),
    );
  }
}
