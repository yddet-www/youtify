import 'package:youtify/utils/db_helper.dart';

class Playlist {
  int? id;
  final String name;
  final String _spotifyId;
  final String? ytId;

  Playlist({
    required String spotfyId,
    required this.name,
    this.ytId,
    this.id,
  }) : _spotifyId = spotfyId;

  String get spotifyId => _spotifyId;

  // Don't even ask to explain the regex
  static String? extractSpotifyPlaylistId(String playlistUrl) {
    RegExp regex = RegExp(
        r'^https:\/\/open\.spotify\.com\/playlist\/([a-zA-Z0-9]+)(?:\?.*)?$');
    Match? match = regex.firstMatch(playlistUrl);

    if (match != null &&
        match.groupCount == 1 &&
        match.group(1)!.length == 22) {
      return match.group(1);
    } else {
      return null;
    }
  }

  Future<void> dbSave() async {
    id = await DBHelper().insert(
        "playlist", {"name": name, "spotify_id": spotifyId, "yt_id": ytId});
  }

  Future<void> dbDelete() async {
    if (id != null) {
      await DBHelper().delete("playlist", id!);
    }
  }

  @override
  String toString() {
    return 'Playlist(Name: $name, Spotify ID: $_spotifyId, YouTube ID: $ytId)';
  }
}
