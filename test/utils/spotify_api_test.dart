import 'package:youtify/models/playlist.dart';
import 'package:youtify/models/song_track.dart';
import 'package:youtify/utils/spotify_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group("Test Spotify API calls", () {
    test("Retrieve a list of tracks from a given playlist ID", () async {
      Playlist brog =
          Playlist(spotfyId: "7fV8B2MP8weKOfJtjfozJZ", name: "brog");
      Playlist laScimmia =
          Playlist(spotfyId: "3v0fhNjJ0m0mqRpDwQeVj9", name: "laScimmia");
      Playlist testPlaylist =
          Playlist(spotfyId: "6qgKM3a04W0cvNsVqaGkY7", name: "TEST");

      List<SongTrack> brogTracks =
          await SpotifyApi.getPlaylistTracks(brog.spotifyId, 1);
      print(brogTracks);
      expect(brogTracks.length, 39);

      List<SongTrack> laScimmiaTracks =
          await SpotifyApi.getPlaylistTracks(laScimmia.spotifyId, 2);
      print(laScimmiaTracks);
      expect(laScimmiaTracks.length, 132);

      List<SongTrack> testTracks =
          await SpotifyApi.getPlaylistTracks(testPlaylist.spotifyId, 3);
      print(testTracks);
      expect(testTracks.length, 2);
    });

    test("Parse Spotify playlist ID from URL", () {
      String url1 =
          "https://open.spotify.com/playlist/78RODnrX7QZuuH4WnwuCTb?si=6f034bb096794f60";
      String url2 =
          "https://open.spotify.com/playlist/3v0fhNjJ0m0mqRpDwQeVj9?si=02a9b4b74d9844e5";

      String invalidUrl1 =
          "https://open.spotify.com/playlist/7fV8B2MP8weKOfJtjfozJZ324?si=4a69821c23354556";
      String invalidUrl2 =
          "https://spotify.com/playlist/7fV8B2MP8weKOfJtjfozJZ324?si=4a69821c23354556";

      expect(Playlist.extractSpotifyPlaylistId(url1), "78RODnrX7QZuuH4WnwuCTb");
      expect(Playlist.extractSpotifyPlaylistId(url2), "3v0fhNjJ0m0mqRpDwQeVj9");

      expect(Playlist.extractSpotifyPlaylistId(invalidUrl1), null);
      expect(Playlist.extractSpotifyPlaylistId(invalidUrl2), null);
    });
  });
}
