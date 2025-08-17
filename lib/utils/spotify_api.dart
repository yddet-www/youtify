import 'dart:convert';

import 'package:youtify/models/song_track.dart';
import 'package:youtify/models/playlist.dart';
import 'package:http/http.dart' as http;

class _SpotifyAuth {
  // HIDE THE CLIENT ID AND SECRET LATER
  static const String _CLIENTID = "KEPO";
  static const String _SECRET = "NGAREP";

  static String? _authToken;
  static DateTime? _expiry;

  static Future<void> setAuthToken() async {
    Uri url = Uri.parse("https://accounts.spotify.com/api/token");
    final response = await http.post(url, headers: {
      "Content-type": "application/x-www-form-urlencoded"
    }, body: {
      "grant_type": "client_credentials",
      "client_id": _CLIENTID,
      "client_secret": _SECRET
    });

    if (response.statusCode == 200) {
      final responseBody = jsonDecode(response.body);
      _authToken = responseBody["access_token"];
      int expiresIn = responseBody["expires_in"];
      _expiry = DateTime.now().add(Duration(seconds: expiresIn));
    } else {
      throw Exception("Failed to retrieve Spotify token: ${response.body}");
    }
  }

  static Future<String> getAuthToken() async {
    if (isExpired) {
      await setAuthToken(); // Await the token setting
    }
    return _authToken!;
  }

  static bool get isExpired =>
      (_expiry == null) ? true : DateTime.now().isAfter(_expiry!);
}

class SpotifyApi {
  static const String _baseRoute = "https://api.spotify.com/v1";

  static Future<Playlist?> getPlaylistInfo(String playlistId) async {
    final String token = await _SpotifyAuth.getAuthToken();

    Uri url = Uri.parse("$_baseRoute/playlists/$playlistId");
    final header = {"Authorization": "Bearer $token"};

    http.Response response = await http.get(url, headers: header);

    if (response.statusCode != 200) {
      print("Failed to retrieve playlist information: ${response.body}");
      return null;
    }

    var playlistObj = jsonDecode(response.body);
    String playlistName = playlistObj["name"];

    Playlist playlist = Playlist(spotfyId: playlistId, name: playlistName);

    return playlist;
  }

  static Future<List<SongTrack>> getPlaylistTracks(
      String playlistId, int dbId) async {
    final String token = await _SpotifyAuth.getAuthToken();

    Uri url = Uri.parse("$_baseRoute/playlists/$playlistId");
    final header = {"Authorization": "Bearer $token"};

    http.Response response = await http.get(url, headers: header);

    if (response.statusCode != 200) {
      throw Exception(
          "Failed to retrieve playlist information: ${response.body}");
    }

    var tracksListObj = jsonDecode(response.body)["tracks"];
    List tracks = [];
    bool hasNextPage = false; // flag to check for next items

    do {
      var itemList = tracksListObj["items"];
      tracks.addAll(itemList);

      String? next = tracksListObj["next"];

      if (next != null) {
        url = Uri.parse(next);
        response = await http.get(url, headers: header);

        if (response.statusCode != 200) {
          throw Exception(
              "Failed to completely traverse playlist for tracks: ${response.body}");
        }

        tracksListObj = jsonDecode(response.body);
        hasNextPage = true;
      } else {
        hasNextPage = false;
      }
    } while (hasNextPage);

    List<SongTrack> parsedTracks = tracks.map((item) {
      var trackObj = item["track"];

      String title = trackObj["name"] as String? ?? "Untitled Track";

      List<String> artistsNames = [];
      artistsNames = (trackObj["artists"] as List)
          .where((artistObj) => (artistObj["name"] as String).isNotEmpty)
          .map((artistObj) => (artistObj["name"] as String))
          .toList();

      late SongTrack track;

      if (artistsNames.isEmpty) {
        track = SongTrack(title: title, playlistId: dbId);
      } else {
        String artists = artistsNames.join(", ");
        track = SongTrack(title: "$title - $artists", playlistId: dbId);
      }

      return track;
    }).toList();

    return parsedTracks;
  }
}
