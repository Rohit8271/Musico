/// A user-created playlist. Songs are referenced by their on_audio_query id.
class PlaylistModel {
  final String id;
  String name;
  List<int> songIds;

  PlaylistModel({
    required this.id,
    required this.name,
    required this.songIds,
  });

  factory PlaylistModel.fromJson(Map<String, dynamic> json) {
    return PlaylistModel(
      id: json['id'] as String,
      name: json['name'] as String,
      songIds: (json['songIds'] as List).map((e) => (e as num).toInt()).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'songIds': songIds,
      };
}
