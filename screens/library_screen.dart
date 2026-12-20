import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../providers/music_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/song_tile.dart';
import '../widgets/mini_player.dart';

/// 我的页：收藏 / 播放历史 / 歌单 / 跑步记录入口
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accent,
          tabs: const [
            Tab(text: '收藏'),
            Tab(text: '历史'),
            Tab(text: '歌单'),
            Tab(text: '跑步'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _songList(provider.favorites, provider, emptyHint: '还没有收藏的歌曲'),
                _songList(provider.recent, provider, emptyHint: '还没有播放记录'),
                _playlistView(provider),
                _runView(provider),
              ],
            ),
          ),
          const MiniPlayer(),
        ],
      ),
    );
  }

  Widget _songList(List<Song> songs, MusicProvider provider,
      {required String emptyHint}) {
    if (songs.isEmpty) {
      return Center(child: Text(emptyHint, style: const TextStyle(color: Colors.grey)));
    }
    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (ctx, i) {
        final song = songs[i];
        return SongTile(
          song: song,
          isPlaying: provider.audio.currentSong?.id == song.id &&
              provider.audio.rawPlayer.playing,
          isFavorite: provider.isFavorite(song.id),
          onTap: () => provider.playList(songs, startIndex: i),
          onFavorite: () => provider.toggleFavorite(song),
        );
      },
    );
  }

  Widget _playlistView(MusicProvider provider) {
    return Stack(
      children: [
        ListView.builder(
          itemCount: provider.playlists.length,
          itemBuilder: (ctx, i) {
            final pl = provider.playlists[i];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.primary.withOpacity(0.1),
                child: Icon(
                  pl.isSystem ? Icons.favorite : Icons.queue_music,
                  color: pl.isSystem ? Colors.red : AppTheme.primary,
                ),
              ),
              title: Text(pl.name),
              subtitle: Text('${pl.songIds.length} 首歌曲'),
              onTap: () {
                final songs = provider.songs
                    .where((s) => pl.songIds.contains(s.id))
                    .toList();
                if (songs.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('歌单还是空的')),
                  );
                  return;
                }
                provider.playList(songs);
              },
              trailing: pl.isSystem
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => provider.deletePlaylist(pl.id),
                    ),
            );
          },
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: 'add_playlist',
            onPressed: () => _showCreatePlaylistDialog(context, provider),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }

  Widget _runView(MusicProvider provider) {
    if (provider.runs.isEmpty) {
      return const Center(
        child: Text('还没有跑步记录，去跑步页开始吧',
            style: TextStyle(color: Colors.grey)),
      );
    }
    return ListView.builder(
      itemCount: provider.runs.length,
      itemBuilder: (ctx, i) {
        final run = provider.runs[i];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppTheme.accent,
              child: Icon(Icons.directions_run, color: Colors.white),
            ),
            title: Text('${run.distanceKm.toStringAsFixed(2)} km'),
            subtitle: Text(
              '${run.startTime.toString().substring(0, 16)} · 时长 ${run.formattedDuration} · 配速 ${run.formattedPace}',
            ),
          ),
        );
      },
    );
  }

  void _showCreatePlaylistDialog(BuildContext context, MusicProvider provider) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建歌单'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '输入歌单名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                provider.createPlaylist(controller.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('创建'),
          ),
        ],
      ),
    );
  }
}
