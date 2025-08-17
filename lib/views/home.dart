import 'dart:io';

import 'package:youtify/controllers/playlist_controller.dart';
import 'package:youtify/utils/db_helper.dart';
import 'package:youtify/utils/google_yt_api.dart';
import 'package:youtify/views/add_playlist_page.dart';
import 'package:youtify/views/track_list_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool _isSignedIn = false;

  @override
  void initState() {
    super.initState();
    _checkSignInStatus();
  }

  Future<void> _checkSignInStatus() async {
    final signedIn = await GoogleSignInAPI.isSignedIn();
    setState(() {
      _isSignedIn = signedIn;
    });
  }

  Future<void> _toggleSignIn() async {
    if (_isSignedIn) {
      await GoogleSignInAPI.signOut();
    } else {
      await GoogleSignInAPI.signIn();
    }
    _isSignedIn = await GoogleSignInAPI.isSignedIn();

    setState(() {});
  }

  // I fucked up the DB
  Future<void> printDatabasePath() async {
    final dbDir = await getApplicationDocumentsDirectory();
    final dbPath = path.join(dbDir.path, 'orders.db');
    print('Database path: $dbPath');
  }

  // I fucked up the DB
  Future<void> deleteDatabaseFile() async {
    final dbDir = await getApplicationDocumentsDirectory();
    final dbPath = path.join(dbDir.path, 'orders.db');

    final dbFile = File(dbPath);

    if (await dbFile.exists()) {
      await dbFile.delete();
      print('Database deleted at $dbPath');
    } else {
      print('Database file does not exist at $dbPath');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
        create: (context) => PlaylistController(),
        child: Builder(builder: (context) {
          final playlistController = context.watch<PlaylistController>();

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                onPressed: _toggleSignIn,
                icon: _isSignedIn
                    ? const Icon(Icons.logout)
                    : const Icon(Icons.login),
              ),
              title: const Text('YouTify'),
              actions: [
                IconButton(
                    onPressed: () async {
                      // await deleteDatabaseFile();
                      await DBHelper().clearAllData();
                      await playlistController.refresh();
                    },
                    icon: const Icon(Icons.delete)),
                IconButton(
                    onPressed: playlistController.isLoading
                        ? null
                        : () async {
                            await playlistController.refresh();
                          },
                    icon: const Icon(Icons.refresh))
              ],
            ),
            body: playlistController.length == 0
                ? const Center(child: Text("Start adding your playlists!"))
                : ListView.builder(
                    itemCount: playlistController.length,
                    itemBuilder: (context, index) {
                      final curr = playlistController.playlists[index];

                      return Dismissible(
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.center,
                          child: const Icon(Icons.delete,
                              color: Colors.white, size: 32),
                        ),
                        key: ValueKey(curr.spotifyId),
                        direction: DismissDirection.horizontal,
                        onDismissed: (direction) {
                          playlistController.removePlaylist(curr.id!);
                        },
                        child: ListTile(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => TrackListPage(
                                      playlistId: curr.id!,
                                      spotifyId: curr.spotifyId,
                                      ytId: curr.ytId!,
                                      playlistName: curr.name))),
                          title: Text(curr.name),
                        ),
                      );
                    }),
            floatingActionButton: FloatingActionButton(
              onPressed: () async {
                final returned = await Navigator.push(
                    context,
                    CupertinoPageRoute(
                        builder: (context) => const AddPlaylistPage()));

                if (returned != null) playlistController.addPlaylist(returned);
              },
              backgroundColor: const Color.fromARGB(255, 166, 58, 80),
              child: const Icon(color: Colors.white, Icons.add),
            ),
          );
        }));
  }
}
