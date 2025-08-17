import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

// DBHelper is a Singleton class (only one instance)
class DBHelper {
  static const String _databaseName = 'orders.db';
  static const int _databaseVersion = 1;

  DBHelper._(); // private constructor (can't be called from outside)

  // the single instance
  static final DBHelper _singleton = DBHelper._();

  // factory constructor that always returns the single instance
  factory DBHelper() => _singleton;

  // the singleton will hold a reference to the database once opened
  Database? _database;

  // initialize the database when it's first requested
  get db async {
    _database ??= await _initDatabase(); // if null, initialize it
    return _database;
  }

  Future<Database> _initDatabase() async {
    var dbDir = await getApplicationDocumentsDirectory();
    var dbPath = path.join(dbDir.path, _databaseName);

    print(dbPath);

    var db = await openDatabase(
      dbPath,
      version: _databaseVersion,
      onCreate: (Database db, int version) async {
        // Enable foreign key constraints
        // Fixes the cascading delete, that is when a deck is deleted, the cards are wiped as well
        await db.execute('PRAGMA foreign_keys = ON');

        // Create the playlist table
        await db.execute('''
          CREATE TABLE playlist(
            id INTEGER PRIMARY KEY,
            name TEXT,
            spotify_id TEXT UNIQUE,
            yt_id TEXT
          )
        ''');

        // Create the song_track table with foreign key referencing playlist.id
        await db.execute('''
          CREATE TABLE song_track(
            id INTEGER PRIMARY KEY,
            yt_id TEXT,
            to_string TEXT,
            is_converted INTEGER DEFAULT 0,
            playlist_id INTEGER,
            FOREIGN KEY (playlist_id) REFERENCES playlist(id) ON DELETE CASCADE,
            UNIQUE (to_string, playlist_id)
          )
        ''');
      },
      onOpen: (Database db) async {
        // Enable foreign key constraints every time database is opened
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );

    return db;
  }

  Future<void> clearAllData() async {
    final db = await this.db;
    final tables = ['playlist', 'song_track'];

    for (var table in tables) {
      await db.delete(table);
    }
  }

  Future<List<Map<String, dynamic>>> query(String table,
      {String? where}) async {
    final db = await this.db;
    return where == null ? db.query(table) : db.query(table, where: where);
  }

  // Lets me toggle the conflict handling
  Future<int> insert(String table, Map<String, dynamic> data,
      {ConflictAlgorithm conflictAlgorithm = ConflictAlgorithm.replace}) async {
    final db = await this.db;
    int id = await db.insert(
      table,
      data,
      conflictAlgorithm: conflictAlgorithm, // Use the passed algorithm
    );
    return id;
  }

  Future<void> update(String table, Map<String, dynamic> data) async {
    final db = await this.db;
    await db.update(
      table,
      data,
      where: 'id = ?',
      whereArgs: [data['id']],
    );
  }

  Future<void> delete(String table, int id) async {
    final db = await this.db;
    await db.delete(
      table,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
