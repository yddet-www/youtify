import 'package:youtify/controllers/song_track_controller.dart';
import 'package:youtify/models/song_track.dart';
import 'package:youtify/utils/daily_quota_manager.dart';
import 'package:youtify/utils/google_yt_api.dart';
import 'package:youtify/utils/spotify_api.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class TrackListPage extends StatefulWidget {
  final int playlistId;
  final String spotifyId;
  final String playlistName;
  final String ytId;

  const TrackListPage(
      {super.key,
      required this.playlistId,
      required this.playlistName,
      required this.spotifyId,
      required this.ytId});

  @override
  State<TrackListPage> createState() => _TrackListPageState();
}

class _TrackListPageState extends State<TrackListPage> {
  late DailyQuotaManager quotaManager;
  int quotaLeft = 0; // Initialize with a default
  String nextReset = ''; // Initialize with a default
  late Future<void> _sync;
  bool _isConverting = false; // New state for conversion in progress

  @override
  void initState() {
    super.initState();
    quotaManager = DailyQuotaManager();
    _updateQuotaDisplay(); // Initial update of quota info
    _sync = syncAndSave();
  }

  void _updateQuotaDisplay() {
    setState(() {
      quotaLeft = quotaManager.getRemainingQuota();
      nextReset = quotaManager.getNextResetTimeUtc().toLocal().toString();
    });
  }

  Future<void> syncAndSave() async {
    var tracks =
        await SpotifyApi.getPlaylistTracks(widget.spotifyId, widget.playlistId);

    for (final t in tracks) {
      await t.dbSave();
    }
  }

  // MODIFIED: Now takes a BuildContext as an argument
  Future<void> _startConversion(BuildContext providerContext) async {
    if (_isConverting) return; // Prevent multiple taps

    setState(() {
      _isConverting = true;
    });

    // Use the passed providerContext to read the controller
    final songTrackController = providerContext.read<SongTrackController>();

    List<SongTrack> toConvert = songTrackController.songTracks
        .where((song) => !song.isConverted)
        .toList();

    int successfulConversions = 0;
    int failedConversions = 0;
    int skippedDueToQuota = 0;

    for (final song in toConvert) {
      bool hasQuota = await quotaManager.tryConsumeQuota();
      if (!hasQuota) {
        skippedDueToQuota =
            toConvert.length - successfulConversions - failedConversions;
        _showSnackBar(
            "Daily quota limit reached for conversions! (${quotaManager.getDailyLimit()} conversions). "
            "Remaining tracks will be converted after next reset: $nextReset.");
        _updateQuotaDisplay();
        break;
      }
      _updateQuotaDisplay();

      String? ytVidId = await YouTubeAPI.fetchSearchVideoId(song.title);

      if (ytVidId == null) {
        print("No video found for: ${song.title}");
        _showSnackBar("No YouTube video found for '${song.title}'. Skipping.");
        failedConversions++;
        continue;
      }

      bool success = await YouTubeAPI.insertToPlaylist( ytVidId, widget.ytId);

      if (!success) {
        print("Failed to insert '${song.title}' to YouTube playlist.");
        _showSnackBar("Failed to add '${song.title}' to YouTube playlist.");
        failedConversions++;
        continue;
      }

      songTrackController.toggleConvert(song.id!);
      successfulConversions++;
    }

    _updateQuotaDisplay();
    setState(() {
      _isConverting = false;
    });

    if (successfulConversions > 0) {
      _showSnackBar("Conversion complete! "
          "Successfully added $successfulConversions tracks. "
          "${failedConversions > 0 ? '$failedConversions failed. ' : ''}"
          "${skippedDueToQuota > 0 ? '$skippedDueToQuota skipped due to quota.' : ''}");
    } else if (failedConversions > 0) {
      _showSnackBar(
          "Conversion completed with errors. $failedConversions tracks failed.");
    } else if (skippedDueToQuota > 0) {
      // Message already shown when quota hit
    } else {
      _showSnackBar(
          "No new tracks to convert, or all tracks already converted.");
    }
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Center(child: Text(message)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
        future: _sync,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Scaffold(
              appBar: AppBar(
                title: Text(widget.playlistName),
              ),
              body: const Center(
                child: CircularProgressIndicator(
                    color: Color.fromARGB(255, 166, 58, 80)),
              ),
            );
          }

          if (snapshot.hasError) {
            return Scaffold(
              appBar: AppBar(
                title: Text(widget.playlistName),
              ),
              body: Center(
                child: Text('Error syncing playlist: ${snapshot.error}'),
              ),
            );
          }

          return ChangeNotifierProvider(
            create: (context) {
              final controller =
                  SongTrackController(playlistId: widget.playlistId);
              controller.refresh();
              return controller;
            },
            // The Builder here is critical to get a context that is a descendant
            // of the ChangeNotifierProvider.
            child: Builder(builder: (providerContext) {
              // RENAMED TO providerContext for clarity
              final songTrackController =
                  providerContext.watch<SongTrackController>();

              return Scaffold(
                appBar: AppBar(
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.playlistName),
                      Text(
                        "$quotaLeft conversions left",
                        style: const TextStyle(fontSize: 14),
                      ),
                      Text(
                        "Next reset: $nextReset",
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      onPressed: (_isConverting || quotaLeft == 0)
                          ? null
                          // Pass the 'providerContext' to the _startConversion method
                          : () async => await _startConversion(providerContext),
                      icon: _isConverting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.play_for_work),
                    )
                  ],
                ),
                body: ListView.builder(
                  itemCount: songTrackController.length,
                  itemBuilder: (context, index) {
                    final curr = songTrackController.songTracks[index];

                    return ListTile(
                        title: Text(curr.title),
                        subtitle: Text(
                            "ID: ${curr.id}, Converted: ${curr.isConverted}"),
                        trailing: curr.isConverted
                            ? const Icon(Icons.queue_music)
                            : const Icon(Icons.youtube_searched_for));
                  },
                ),
              );
            }),
          );
        });
  }
}
