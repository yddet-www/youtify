import 'package:youtify/utils/db_helper.dart';
import 'package:flutter/material.dart';
import 'package:youtify/models/playlist.dart';

class PlaylistController extends ChangeNotifier {
  List<Playlist> _playlists = [];
  bool _isLoading = false;

  List<Playlist> get playlists => _playlists;

  PlaylistController() {
    _loadPlaylist();
  }

  bool get isLoading => _isLoading;
  int get length => _playlists.length;

  // Maybe making it public was the better way around this
  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();

    await _loadPlaylist();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadPlaylist() async {
    final List<Map<String, dynamic>> data = await DBHelper().query("playlist");

    List<Playlist> playlists = data
        .map((p) => Playlist(
            id: p["id"],
            spotfyId: p["spotify_id"],
            name: p["name"],
            ytId: p["yt_id"]))
        .toList();

    _playlists = playlists;
    notifyListeners();
  }

  Future<void> addPlaylist(Playlist newPlaylist) async {
    _playlists.removeWhere((p) => p.spotifyId == newPlaylist.spotifyId);
    _playlists.add(newPlaylist);

    notifyListeners();
  }

  Future<void> removePlaylist(int id) async {
    final index = _playlists.indexWhere((playlist) => playlist.id == id);

    if (index != -1) {
      final removed = _playlists.removeAt(index);
      await removed.dbDelete(); // If there's unexpected behaviour, await this
    }

    notifyListeners();
  }
}
