import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/music_provider.dart';
import '../widgets/song_tile.dart';
import '../widgets/mini_player.dart';

/// 搜索页（V1：搜索本地曲库；在线曲库接口预留）
class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MusicProvider>();

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          onChanged: (v) => provider.setSearchKeyword(v),
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: const InputDecoration(
            hintText: '搜索歌曲、歌手、专辑',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            prefixIcon: Icon(Icons.search, color: Colors.white70),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: provider.searchResults.isEmpty
                ? const Center(
                    child: Text(
                      '没有找到匹配的歌曲',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    itemCount: provider.searchResults.length,
                    itemBuilder: (ctx, i) {
                      final song = provider.searchResults[i];
                      return SongTile(
                        song: song,
                        isPlaying:
                            provider.audio.currentSong?.id == song.id &&
                                provider.audio.rawPlayer.playing,
                        isFavorite: provider.isFavorite(song.id),
                        onTap: () => provider.playList(provider.searchResults,
                            startIndex: i),
                        onFavorite: () => provider.toggleFavorite(song),
                      );
                    },
                  ),
          ),
          const MiniPlayer(),
        ],
      ),
    );
  }
}
