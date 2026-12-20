/// 歌单模型（V1：自建歌单 + 系统歌单，支持在线/本地混合编排）
class Playlist {
  final String id;
  final String name;
  final String? description;
  final String? coverPath;
  final List<String> songIds; // 歌曲ID列表（本地路径 或 在线曲库ID）
  final bool isSystem;        // 是否为系统歌单（如"我喜欢的音乐"）

  const Playlist({
    required this.id,
    required this.name,
    this.description,
    this.coverPath,
    required this.songIds,
    this.isSystem = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'coverPath': coverPath,
        'songIds': songIds.join(','),
        'isSystem': isSystem ? 1 : 0,
      };

  factory Playlist.fromMap(Map<String, dynamic> map) => Playlist(
        id: map['id'] as String,
        name: map['name'] as String,
        description: map['description'] as String?,
        coverPath: map['coverPath'] as String?,
        songIds: (map['songIds'] as String?)?.split(',').where((s) => s.isNotEmpty).toList() ?? [],
        isSystem: map['isSystem'] == 1,
      );

  Playlist copyWith({
    String? name,
    String? description,
    List<String>? songIds,
  }) =>
      Playlist(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        coverPath: coverPath,
        songIds: songIds ?? this.songIds,
        isSystem: isSystem,
      );
}
