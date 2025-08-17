import 'package:youtify/models/playlist.dart';
import 'package:youtify/utils/google_yt_api.dart';
import 'package:youtify/utils/spotify_api.dart';
import 'package:flutter/material.dart';

class AddPlaylistPage extends StatefulWidget {
  const AddPlaylistPage({super.key});

  @override
  State<AddPlaylistPage> createState() => _AddPlaylistPageState();
}

class _AddPlaylistPageState extends State<AddPlaylistPage> {
  late TextEditingController spotifyLink;
  bool _isLoading = false; // Add a loading state

  @override
  void initState() {
    super.initState();
    spotifyLink = TextEditingController();
  }

  @override
  void dispose() {
    spotifyLink.dispose(); // Dispose the controller
    super.dispose();
  }

  // Extracted the conversion logic into a separate method
  Future<void> _convertPlaylist() async {
    // Set loading state to true
    setState(() {
      _isLoading = true;
    });

    try {
      String? spotifyId = Playlist.extractSpotifyPlaylistId(spotifyLink.text);

      if (spotifyId == null) {
        _showSnackBar("URL invalid! Check your share link!");
        return;
      }

      final playlist = await SpotifyApi.getPlaylistInfo(spotifyId.trim());

      if (!mounted) return; // Check context after async call

      if (playlist == null) {
        _showSnackBar("Invalid playlist! Make sure it is public!");
        return;
      }

      final newYtPlaylistId =
          await YouTubeAPI.createNewPlaylistId(playlist.name);

      if (!mounted) return; // Check context after async call

      if (newYtPlaylistId == null) {
        _showSnackBar("Failed to create YouTube playlist.");
        return;
      }

      final updatedPlaylist = Playlist(
        spotfyId: playlist.spotifyId,
        name: playlist.name,
        ytId: newYtPlaylistId, // Assign the new YouTube playlist ID
        id: playlist.id, // Preserve existing ID if any
      );

      await updatedPlaylist.dbSave(); // Save the playlist with the new YT ID

      if (!mounted) return;

      Navigator.pop(context, updatedPlaylist); // Pop with the updated playlist
    } catch (e) {
      _showSnackBar("An unexpected error occurred: $e");
      print("Error during playlist conversion: $e"); // Log the error
    } finally {
      // Always set loading state to false
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(child: Text(message)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pick a playlist!")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize
                .min, // Use min to prevent excessive vertical spacing
            children: [
              const Text("Paste your Spotify playlist's share link below!"),
              const SizedBox(
                  height:
                      8), // Replaced `spacing` from `Column` which isn't a standard prop
              TextField(
                controller: spotifyLink,
                decoration: const InputDecoration(
                  hintText: "e.g., https://open.spotify.com/playlist/...",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(
                  height: 16), // Spacing between TextField and Button
              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : _convertPlaylist, // Disable button when loading
                child: _isLoading
                    ? const CircularProgressIndicator(
                        color: Colors.white) // Show loading indicator
                    : const Text("Convert!"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
