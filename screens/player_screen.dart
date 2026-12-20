import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:just_audio/just_audio.dart';
import '../providers/music_provider.dart';
import '../theme/app_theme.dart';

/// 全屏播放器页
class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();
    final audio = provider.audio;
    final song = audio.currentSong;

    if (song == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('正在播放')),
        body: const Center(child: Text('还没有播放歌曲')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          children: [
            Text('永恒的歌', style: TextStyle(fontSize: 16)),
            Text('奔跑不止，歌亦永恒',
                style: TextStyle(fontSize: 10, color: Colors.white70)),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primary, Color(0xFF0F2027)],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 40),
            // 封面占位
            Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.album, size: 120, color: Colors.white70),
            ),
            const SizedBox(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  Text(
                    song.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${song.artist} · ${song.album}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // 进度条
            StreamBuilder<Duration>(
              stream: audio.rawPlayer.positionStream,
              builder: (context, snapshot) {
                final position = snapshot.data ?? Duration.zero;
                final total = audio.rawPlayer.duration ?? Duration.zero;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      Slider(
                        value: position.inSeconds.toDouble().clamp(
                            0.0,
                            total.inSeconds.toDouble().clamp(0.0, 1.0) == 0
                                ? 1.0
                                : total.inSeconds.toDouble(),
                          ),
                        max: total.inSeconds.toDouble().clamp(0.0, 1.0) == 0
                            ? 1.0
                            : total.inSeconds.toDouble(),
                        activeColor: AppTheme.accent,
                        inactiveColor: Colors.white30,
                        onChanged: (value) =>
                            audio.seekTo(Duration(seconds: value.toInt())),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_formatDuration(position),
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                            Text(_formatDuration(total),
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            // 播放控制
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: Icon(
                    provider.isFavorite(song.id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: provider.isFavorite(song.id)
                        ? Colors.red
                        : Colors.white,
                    size: 28,
                  ),
                  onPressed: () => provider.toggleFavorite(song),
                ),
                IconButton(
                  icon: const Icon(Icons.skip_previous,
                      color: Colors.white, size: 36),
                  onPressed: () => provider.previous(),
                ),
                StreamBuilder<bool>(
                  stream: audio.rawPlayer.playingStream,
                  builder: (context, snapshot) {
                    final playing = snapshot.data ?? false;
                    return CircleAvatar(
                      radius: 36,
                      backgroundColor: AppTheme.accent,
                      child: IconButton(
                        icon: Icon(
                          playing ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                          size: 36,
                        ),
                        onPressed: () => provider.togglePlay(),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next,
                      color: Colors.white, size: 36),
                  onPressed: () => provider.next(),
                ),
                IconButton(
                  icon: const Icon(Icons.repeat, color: Colors.white, size: 28),
                  onPressed: () async {
                    // 循环模式切换：off -> all -> one
                    await audio.setLoopMode(LoopMode.all);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
