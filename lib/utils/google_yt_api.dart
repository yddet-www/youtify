import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:googleapis/youtube/v3.dart' as youtube;
import 'package:http/http.dart' as http;

class GoogleSignInAPI {
  static final _googleSignIn = GoogleSignIn(
    scopes: <String>[
      youtube.YouTubeApi.youtubeForceSslScope,
      'email',
      'profile',
    ],
  );

  static get googleSignIn => _googleSignIn;
  static Future<GoogleSignInAccount?> signIn() => _googleSignIn.signIn();
  static Future<GoogleSignInAccount?> signOut() => _googleSignIn.signOut();
  static Future<bool> isSignedIn() => _googleSignIn.isSignedIn();

  static Future<http.Client?> _getAuthenticatedClient() async {
    final GoogleSignInAccount? currentUser = _googleSignIn.currentUser;

    if (currentUser == null) {
      print(
        'GoogleSignInAPI: No user signed in, cannot create authenticated client.',
      );
      return null;
    }

    try {
      print('GoogleSignInAPI: Getting authentication credentials...');
      final GoogleSignInAuthentication googleAuth =
          await currentUser.authentication;
      final accessToken = googleAuth.accessToken;
      final idToken = googleAuth.idToken; // Can be null depending on scopes

      if (accessToken == null) {
        print(
          'GoogleSignInAPI: Access token is null, cannot create authenticated client.',
        );
        return null;
      }

      // Create an AutoRefreshingAuthClient.
      // The expiry is an estimate; the client handles actual refresh logic.
      final client = auth.authenticatedClient(
        http.Client(),
        auth.AccessCredentials(
          auth.AccessToken(
            'Bearer', // Token type
            accessToken,
            DateTime.now().toUtc().add(
              const Duration(hours: 1),
            ), // Estimated expiry
          ),
          idToken,
          _googleSignIn.scopes, // Re-use the scopes that were granted
        ),
      );
      print('GoogleSignInAPI: Authenticated HTTP client created.');
      return client;
    } catch (e) {
      print('GoogleSignInAPI: Error getting authenticated client: $e');
      return null;
    }
  }
}

class YouTubeAPI {
  static Future<String?> fetchSearchVideoId(String toSearch) async {
    if (await GoogleSignInAPI.isSignedIn()) {
      final GoogleSignInAccount? user = await GoogleSignInAPI.signIn();

      if (user == null) {
        print("YouTubeAPI: Sign in failed.");
        return null;
      }
    }

    http.Client? client = await GoogleSignInAPI._getAuthenticatedClient();

    if (client == null) {
      print("YouTubeAPI: Failed to get an authenticated client.");
      return null;
    }

    String? videoId;

    try {
      final youtube.YouTubeApi youtubeApi = youtube.YouTubeApi(client);

      final response = await youtubeApi.search.list(
        ["id", "snippet"],
        q: toSearch,
        type: ['video'],
        maxResults: 1, // Only take most relevant
        order: 'relevance',
      );

      if (response.items != null && response.items!.isNotEmpty) {
        final item = response.items![0];

        if (item.id?.kind == 'youtube#video') {
          print('Title: ${item.snippet?.title}'); // Title from snippet
          print('Video ID: ${item.id?.videoId}'); // Video ID from id part
          print('---------------------------------');

          videoId = item.id?.videoId;
        } else {
          // Search result is not a video
          print('No search results found for "$toSearch"');
        }
      } else {
        print('No search results found for "$toSearch".');
      }
    } catch (e) {
      print('Error fetching YouTube channel info: $e');
    } finally {
      client.close();
      print('YouTubeAPI: Authenticated client closed.');
    }

    return videoId;
  }

  static Future<String?> createNewPlaylistId(String title) async {
    if (await GoogleSignInAPI.isSignedIn()) {
      final GoogleSignInAccount? user = await GoogleSignInAPI.signIn();

      if (user == null) {
        print("YouTubeAPI: Sign in failed.");
        return null;
      }
    }

    http.Client? client = await GoogleSignInAPI._getAuthenticatedClient();

    if (client == null) {
      print("YouTubeAPI: Failed to get an authenticated client.");
      return null;
    }

    String? playlistId;

    try {
      final youtube.YouTubeApi youtubeApi = youtube.YouTubeApi(client);

      // Create the Playlist resource
      final playlistSnippet = youtube.PlaylistSnippet()
        ..title = title
        ..description = "Playlist from Spotify converted using YouTify";

      final playlistStatus = youtube.PlaylistStatus()..privacyStatus = "public";

      final playlist = youtube.Playlist()
        ..snippet = playlistSnippet
        ..status = playlistStatus;

      final response = await youtubeApi.playlists.insert(playlist, [
        "snippet",
        "status",
      ]);

      if (response.id != null) {
        playlistId = response.id;
        print('Playlist created successfully!');
        print('Title: ${response.snippet?.title}');
        print('Playlist ID: ${response.id}');
        print('Privacy Status: ${response.status?.privacyStatus}');
      } else {
        print('Failed to get playlist ID from response.');
      }
    } catch (e) {
      print('Error fetching YouTube channel info: $e');

      // AI helped me here T_T
      if (e is youtube.DetailedApiRequestError) {
        print('YouTube API Error Status: ${e.status}'); // Should be 400
        print('YouTube API Error Message: ${e.message}'); // Still 'status'
        for (var err in e.errors) {
          print('  Error Domain: ${err.domain}');
          print(
            '  Error Reason: ${err.reason}',
          ); // <<-- THIS IS THE ONE YOU NEED!
          print('  Error Extended Help: ${err.extendedHelp}');
          print('  Error Location: ${err.location}');
          print('  Error Location Type: ${err.locationType}');
        }
      } else {
        print('Non-API error during playlist creation: $e');
      }
    } finally {
      client.close();
      print('YouTubeAPI: Authenticated client closed.');
    }

    return playlistId;
  }

  static Future<bool> insertToPlaylist(
    String videoId,
    String playlistId,
  ) async {
    bool success = false;

    if (await GoogleSignInAPI.isSignedIn()) {
      final GoogleSignInAccount? user = await GoogleSignInAPI.signIn();

      if (user == null) {
        print("YouTubeAPI: Sign in failed.");
        return success;
      }
    }

    http.Client? client = await GoogleSignInAPI._getAuthenticatedClient();

    if (client == null) {
      print("YouTubeAPI: Failed to get an authenticated client.");
      return success;
    }

    try {
      final youtube.YouTubeApi youtubeApi = youtube.YouTubeApi(client);

      final resourceId = youtube.ResourceId()
        ..kind =
            'youtube#video' // Specify that this is a video
        ..videoId = videoId;

      final snippet = youtube.PlaylistItemSnippet()
        ..playlistId =
            playlistId // The ID of the target playlist
        ..resourceId = resourceId; // The video resource to add

      final playlistItem = youtube.PlaylistItem()..snippet = snippet;

      final response = await youtubeApi.playlistItems.insert(playlistItem, [
        "snippet",
      ]);

      if (response.id != null) {
        success = true; // Set success to true
        print(
          'Video "${response.snippet?.title}" (ID: $videoId) inserted successfully into playlist (ID: $playlistId)!',
        );
        print('PlaylistItem ID: ${response.id}');
      } else {
        print(
          'Failed to get playlist item ID from response for video $videoId in playlist $playlistId.',
        );
      }
    } catch (e) {
      print('Error fetching YouTube channel info: $e');
    } finally {
      client.close();
      print('YouTubeAPI: Authenticated client closed.');
    }

    return success;
  }
}
