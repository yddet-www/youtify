import 'package:youtify/models/song_track.dart';
import 'package:youtify/utils/db_helper.dart';
import 'package:flutter/widgets.dart';

class SongTrackController extends ChangeNotifier {
  final int _playlistId;
  List<SongTrack> _songTracks = [];

  List<SongTrack> get songTracks => _songTracks;
  int get length => _songTracks.length;

  SongTrackController({required int playlistId}) : _playlistId = playlistId {
    _loadSongTracks();
  }

  Future<void> refresh() async {
    _loadSongTracks();
  }

  Future<void> _loadSongTracks() async {
    final List<Map<String, dynamic>> data = await DBHelper()
        .query("song_track", where: "playlist_id = $_playlistId");

    List<SongTrack> songs = data
        .map((s) => SongTrack(
            title: s["to_string"],
            ytId: s["yt_id"],
            id: s["id"],
            playlistId: s["playlist_id"],
            isConverted: (s["is_converted"] as int) == 1))
        .toList();

    _songTracks = songs;
    notifyListeners();
  }

  Future<void> toggleConvert(int id) async {
    final SongTrack song =
        _songTracks.firstWhere((songtrack) => songtrack.id == id);
    song.toggleConvert();
    await song.dbUpdate();
    notifyListeners();
  }
}
