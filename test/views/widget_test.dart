import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:youtify/views/home.dart';
import 'package:youtify/views/add_playlist_page.dart';
import 'package:youtify/controllers/playlist_controller.dart';
import 'package:youtify/controllers/song_track_controller.dart';
import 'package:youtify/models/playlist.dart';
import 'package:youtify/models/song_track.dart';

class MockPlaylistController extends PlaylistController {
  List<Playlist> _mockPlaylists = [];
  bool _mockIsLoading = false;

  @override
  List<Playlist> get playlists => _mockPlaylists;

  @override
  int get length => _mockPlaylists.length;

  @override
  bool get isLoading => _mockIsLoading;

  void setPlaylists(List<Playlist> playlists) {
    _mockPlaylists = playlists;
    notifyListeners();
  }

  void setLoading(bool loading) {
    _mockIsLoading = loading;
    notifyListeners();
  }

  @override
  Future<void> refresh() async {
    // Mock implementation
    await Future.delayed(const Duration(milliseconds: 100));
  }

  @override
  Future<void> removePlaylist(int id) async {
    _mockPlaylists.removeWhere((playlist) => playlist.id == id);
    notifyListeners();
  }

  @override
  Future<void> addPlaylist(Playlist playlist) async {
    _mockPlaylists.add(playlist);
    notifyListeners();
  }
}

class MockSongTrackController extends SongTrackController {
  List<SongTrack> _mockSongTracks = [];

  MockSongTrackController({required int playlistId})
      : super(playlistId: playlistId);

  @override
  List<SongTrack> get songTracks => _mockSongTracks;

  @override
  int get length => _mockSongTracks.length;

  void setSongTracks(List<SongTrack> tracks) {
    _mockSongTracks = tracks;
    notifyListeners();
  }

  @override
  Future<void> refresh() async {
    // Mock implementation
    await Future.delayed(const Duration(milliseconds: 100));
  }

  @override
  Future<void> toggleConvert(int id) async {
    final index = _mockSongTracks.indexWhere((track) => track.id == id);
    if (index != -1) {
      _mockSongTracks[index] = SongTrack(
        id: _mockSongTracks[index].id,
        title: _mockSongTracks[index].title,
        playlistId: _mockSongTracks[index].playlistId,
        isConverted: !_mockSongTracks[index].isConverted,
      );
      notifyListeners();
    }
  }
}

void main() {
  group("Home Widget Tests", () {
    testWidgets("Home displays empty state when no playlists exist",
        (WidgetTester tester) async {
      // Arrange
      final mockController = MockPlaylistController();
      mockController.setPlaylists([]);

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<PlaylistController>.value(
            value: mockController,
            child: const Home(),
          ),
        ),
      );

      // Assert
      expect(find.text("Start adding your playlists!"), findsOneWidget);
      expect(find.byType(ListView), findsNothing);
    });

    testWidgets("Home shows correct app bar with title and action buttons",
        (WidgetTester tester) async {
      // Arrange
      final mockController = MockPlaylistController();
      mockController.setPlaylists([]);

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<PlaylistController>.value(
            value: mockController,
            child: const Home(),
          ),
        ),
      );

      // Assert
      expect(find.text("YouTify"), findsOneWidget);
      expect(find.byIcon(Icons.delete), findsOneWidget);
      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    testWidgets("Home refresh button triggers refresh",
        (WidgetTester tester) async {
      // Arrange
      final mockController = MockPlaylistController();
      mockController.setPlaylists([]);

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<PlaylistController>.value(
            value: mockController,
            child: const Home(),
          ),
        ),
      );

      // Find and tap refresh button
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pump();

      // Assert - The test passes if no exception is thrown
      expect(find.byIcon(Icons.refresh), findsOneWidget);
    });

    testWidgets("Home floating action button is present and tappable",
        (WidgetTester tester) async {
      // Arrange
      final mockController = MockPlaylistController();
      mockController.setPlaylists([]);

      // Act
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<PlaylistController>.value(
            value: mockController,
            child: const Home(),
          ),
        ),
      );

      // Assert
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);

      // Test that it"s tappable
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Should navigate to AddPlaylistPage
      expect(find.byType(AddPlaylistPage), findsOneWidget);
    });
  });

  group("AddPlaylistPage Widget Tests", () {
    testWidgets("AddPlaylistPage displays correct UI elements",
        (WidgetTester tester) async {
      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: AddPlaylistPage(),
        ),
      );

      // Assert
      expect(find.text("Pick a playlist!"), findsOneWidget);
      expect(find.text("Paste your Spotify playlist\"s share link below!"),
          findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text("Convert!"), findsOneWidget);
      expect(find.byType(ElevatedButton), findsOneWidget);
    });

    testWidgets("AddPlaylistPage text field accepts input",
        (WidgetTester tester) async {
      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: AddPlaylistPage(),
        ),
      );

      const testUrl = "https://open.spotify.com/playlist/test123";
      await tester.enterText(find.byType(TextField), testUrl);
      await tester.pump();

      // Assert
      expect(find.text(testUrl), findsOneWidget);
    });

    testWidgets("AddPlaylistPage shows snackbar for invalid URL",
        (WidgetTester tester) async {
      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: AddPlaylistPage(),
        ),
      );

      // Enter invalid URL
      await tester.enterText(find.byType(TextField), "invalid url");
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text("URL invalid! Check your share link!"), findsOneWidget);
    });
  });

  group("Widget Interaction Tests", () {
    testWidgets("Navigation from Home to AddPlaylistPage and back",
        (WidgetTester tester) async {
      // Arrange
      final mockController = MockPlaylistController();
      mockController.setPlaylists([]);

      // Act - Start at Home
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<PlaylistController>.value(
            value: mockController,
            child: const Home(),
          ),
        ),
      );

      // Verify we"re on Home
      expect(find.text("YouTify"), findsOneWidget);

      // Navigate to AddPlaylistPage
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // Verify we"re on AddPlaylistPage
      expect(find.text("Pick a playlist!"), findsOneWidget);

      // Navigate back
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Assert we"re back on Home
      expect(find.text("YouTify"), findsOneWidget);
    });
  });

  group("Edge Cases and Error States", () {
    testWidgets("AddPlaylistPage handles empty input",
        (WidgetTester tester) async {
      // Act
      await tester.pumpWidget(
        const MaterialApp(
          home: AddPlaylistPage(),
        ),
      );

      // Tap convert button without entering text
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      // Assert - Should show error message
      expect(find.text("URL invalid! Check your share link!"), findsOneWidget);
    });
  });
}
