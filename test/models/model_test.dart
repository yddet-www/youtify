import 'package:flutter_test/flutter_test.dart';
import 'package:youtify/models/song_track.dart';
import 'package:youtify/models/playlist.dart';

void main() {
  group("SongTrack", () {
    test("SongTrack can be instantiated with title and artists", () {
      final song =
          SongTrack(title: "Test Song - Artist A, Artist B", playlistId: 6);

      expect(song.title, "Test Song - Artist A, Artist B");
    });

    test("toString() returns title - artist for a single artist", () {
      final song =
          SongTrack(title: "My Single - Solo Performer", playlistId: 8);
      expect(song.toString(), "My Single - Solo Performer");
    });
  });

  group('Playlist', () {
    // Test case 1: Constructor with all required fields
    test('Playlist can be instantiated with Spotify and YouTube IDs', () {
      final playlist = Playlist(
          spotfyId: 'spotify123', ytId: 'youtube456', name: 'playlist123');

      expect(playlist.spotifyId, 'spotify123');
      expect(playlist.ytId, 'youtube456');
      expect(playlist.name, 'playlist123');
    });

    test('toString() provides a human-readable representation', () {
      final playlist = Playlist(
          spotfyId: 'spotify111', ytId: 'youtube222', name: 'playlist111');
      expect(playlist.toString(),
          'Playlist(Name: playlist111, Spotify ID: spotify111, YouTube ID: youtube222, Tracks Count: 0)');

      final playlistWithTracks = Playlist(
        spotfyId: 'spotify333',
        ytId: 'youtube444',
        name: 'playlist333',
      );
      expect(playlistWithTracks.toString(),
          'Playlist(Name: playlist333, Spotify ID: spotify333, YouTube ID: youtube444');
    });
  });
}
