import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/music_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/song_tile.dart';
import '../widgets/mini_player.dart';
import '../main.dart' show pageIndex;

/// 首页（发现）：品牌语 + 最近播放 + 曲库入口 + 快捷跑步
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('永恒的歌'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '扫描本地音乐',
            onPressed: () async {
              final count = await provider.scanLocalMusic();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('已导入 $count 首本地音乐')),
                );
              }
            },
          ),
        ],
      ),
      body: provider.isLoading && provider.songs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      // 品牌横幅
                      SliverToBoxAdapter(child: _buildBanner(context)),
                      // 快捷入口
                      SliverToBoxAdapter(child: _buildQuickActions(context)),
                      // 最近播放
                      if (provider.recent.isNotEmpty)
                        SliverToBoxAdapter(
                          child: _buildSectionTitle('最近播放'),
                        ),
                      if (provider.recent.isNotEmpty)
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) {
                              final song = provider.recent[i];
                              return SongTile(
                                song: song,
                                isPlaying:
                                    provider.audio.currentSong?.id == song.id &&
                                        provider.audio.rawPlayer.playing,
                                isFavorite: provider.isFavorite(song.id),
                                onTap: () => provider.playList(provider.recent,
                                    startIndex: i),
                                onFavorite: () => provider.toggleFavorite(song),
                              );
                            },
                            childCount: provider.recent.length > 5
                                ? 5
                                : provider.recent.length,
                          ),
                        ),
                      // 全部歌曲
                      SliverToBoxAdapter(
                        child: _buildSectionTitle(
                          '全部歌曲 (${provider.songs.length})',
                        ),
                      ),
                      if (provider.songs.isEmpty)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(
                              child: Text(
                                '还没有歌曲，点右上角刷新扫描本地音乐',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppTheme.textSecondary),
                              ),
                            ),
                          ),
                        )
                      else
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (ctx, i) {
                              final song = provider.songs[i];
                              return SongTile(
                                song: song,
                                isPlaying:
                                    provider.audio.currentSong?.id == song.id &&
                                        provider.audio.rawPlayer.playing,
                                isFavorite: provider.isFavorite(song.id),
                                onTap: () => provider.playList(provider.songs,
                                    startIndex: i),
                                onFavorite: () => provider.toggleFavorite(song),
                              );
                            },
                            childCount: provider.songs.length,
                          ),
                        ),
                    ],
                  ),
                ),
                const MiniPlayer(),
              ],
            ),
    );
  }

  Widget _buildBanner(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          Text(
            '奔跑不止，歌亦永恒',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 8),
          Text(
            '让每一步都有歌相伴',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _actionCard(
              icon: Icons.favorite,
              label: '我喜欢的',
              color: Colors.red,
              onTap: () {
                final favs = provider.favorites;
                if (favs.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('还没有收藏的歌曲')),
                  );
                  return;
                }
                provider.playList(favs);
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _actionCard(
              icon: Icons.directions_run,
              label: '去跑步',
              color: AppTheme.accent,
              onTap: () => pageIndex.value = 3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}
