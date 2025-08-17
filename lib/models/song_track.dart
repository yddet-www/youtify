import 'package:youtify/utils/db_helper.dart';
import 'package:sqflite/sqlite_api.dart';

class SongTrack {
  int? id;
  final String
      _title; // I'm combining both title and artists for 1) Simplicity especially on the database, 2) It's useless to separate anyways
  bool _isConverted; // Flip to true once it is inserted to playlist
  String? ytId;
  final int playlistId;

  SongTrack(
      {required String title,
      required this.playlistId,
      this.ytId,
      this.id,
      bool isConverted = false})
      : _title = title,
        _isConverted = isConverted;

  String get title => _title;

  void toggleConvert() => _isConverted = true;
  bool get isConverted => _isConverted;

  Future<void> dbSave() async {
    id = await DBHelper().insert(
        "song_track",
        {
          "to_string": _title,
          "yt_id": ytId,
          "is_converted": _isConverted ? 1 : 0,
          "playlist_id": playlistId
        },
        conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> dbUpdate() async {
    await DBHelper()
        .update("song_track", {"id": id, "is_converted": _isConverted ? 1 : 0});
  }

  @override
  String toString() {
    return _title;
  }
}
