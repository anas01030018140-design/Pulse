import 'services/library_service.dart';
import 'services/lyrics_service.dart';
import 'services/playlist_service.dart';
import 'services/player_service.dart';
import 'services/stats_service.dart';
import 'theme/settings_controller.dart';

/// App-wide singletons.
final settings = SettingsController();
final musicLib = LibraryService();
final audio = PlayerService(musicLib);
final stats = StatsService(musicLib);
final playlists = PlaylistService(musicLib);
final lyricsService = LyricsService();
