import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindpulse_api/api.dart';

import '../../core/session.dart';

/// The six moods, in picker order, with their emoji (same as the web).
const musicMoods = ['low', 'anxious', 'angry', 'tired', 'neutral', 'happy'];
const moodEmoji = {'low': '🌧️', 'anxious': '🌊', 'angry': '🔥', 'tired': '🌙', 'neutral': '☁️', 'happy': '☀️'};

class Track {
  Track({
    required this.id, required this.source, required this.externalId, required this.title, required this.artist,
    this.durationSec, this.artworkUrl, this.streamUrl, this.licence, this.pageUrl,
    this.moodTags = const [], this.energy = 2, this.instrumental = false, this.favourite = false, this.opinion,
    this.available = true, this.playedAt,
  });
  final String id, source, externalId, title, artist;
  final int? durationSec;
  final String? artworkUrl, streamUrl, licence, pageUrl;
  final List<String> moodTags;
  final int energy;
  final bool instrumental;
  final bool favourite;
  final String? opinion;
  /// False when the provider said the song is gone: shown greyed with Remove, never removed by itself.
  final bool available;
  /// Recently Played only: when it was last played.
  final DateTime? playedAt;

  bool get isYoutube => source == 'youtube';
  bool get isBundled => source == 'bundled';
  /// Bundled tracks ship inside the app (assets/music/…), so they play offline.
  String? get assetPath => isBundled ? 'music/$externalId.mp3' : null;
  /// Every song but a YouTube link plays here: our own from the app, the rest through a short-lived link from the API.
  bool get playable => !isYoutube && available;
  /// The catalogue reference ("audius:D7KyD", "jamendo:123", "local:calm-01").
  String get ref => '${isBundled ? 'local' : source}:$externalId';

  factory Track.fromJson(Map<String, dynamic> j) => Track(
        id: j['id'] as String,
        source: j['source'] as String,
        externalId: j['externalId'] as String,
        title: j['title'] as String,
        artist: j['artist'] as String,
        durationSec: (j['durationSec'] as num?)?.toInt(),
        artworkUrl: j['artworkUrl'] as String?,
        streamUrl: j['streamUrl'] as String?,
        licence: j['licence'] as String?,
        pageUrl: j['pageUrl'] as String?,
        moodTags: [for (final m in (j['moodTags'] as List? ?? const [])) m as String],
        energy: (j['energy'] as num?)?.toInt() ?? 2,
        instrumental: j['instrumental'] == true,
        favourite: j['favourite'] == true,
        opinion: j['opinion'] as String?,
        available: j['available'] != false,
        playedAt: DateTime.tryParse(j['playedAt'] as String? ?? ''),
      );

  Track copyWith({bool? favourite}) => Track(
        id: id, source: source, externalId: externalId, title: title, artist: artist, durationSec: durationSec, artworkUrl: artworkUrl,
        streamUrl: streamUrl, licence: licence, pageUrl: pageUrl, moodTags: moodTags, energy: energy, instrumental: instrumental,
        favourite: favourite ?? this.favourite, opinion: opinion, available: available, playedAt: playedAt,
      );
}

/// The six categories (home rows, chips, See all), in home order; Trending is a seventh row.
const musicCategories = ['calm', 'sleep', 'focus', 'happy', 'meditation', 'stress', 'bangla'];
const musicRows = [...musicCategories, 'trending'];

/// A song in the large catalogue (home rows, category pages, search). `ref` ("audius:D7KyD") is its id;
/// it has no audio link: playing it asks the API for playable rows first.
class Item {
  Item({
    required this.ref, required this.title, required this.artist, this.artworkUrl, this.durationSec = 0,
    required this.providerName, required this.providerUrl, this.licenceLabel, this.licenceUrl, this.inLibrary = false,
  });
  final String ref, title, artist, providerName, providerUrl;
  final String? artworkUrl, licenceLabel, licenceUrl;
  final int durationSec;
  final bool inLibrary;
  bool get isBundled => ref.startsWith('local:');

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        ref: j['ref'] as String,
        title: j['title'] as String,
        artist: j['artist'] as String,
        artworkUrl: j['artworkUrl'] as String?,
        durationSec: (j['durationSec'] as num?)?.toInt() ?? 0,
        providerName: j['providerName'] as String? ?? '',
        providerUrl: j['providerUrl'] as String? ?? '',
        licenceLabel: (j['licence'] as Map?)?['label'] as String?,
        licenceUrl: (j['licence'] as Map?)?['url'] as String?,
        inLibrary: j['inLibrary'] == true,
      );
}

/// One page of a category, Trending or a search. `support`: the server's crisis check asks to show support.
class ItemPage {
  ItemPage(this.items, this.nextCursor, {this.partial = false, this.support = false});
  final List<Item> items;
  final String? nextCursor;
  final bool partial, support;
}

class MoodInfo {
  MoodInfo(this.suggested, this.instrumentalByMood);
  final String? suggested;
  final Map<String, bool> instrumentalByMood;
}

class Mix {
  Mix({required this.mood, required this.instrumental, required this.fallback, required this.tracks, this.supportEventId});
  final String mood;
  final bool instrumental, fallback;
  final List<Track> tracks;
  /// Set when an emergency hasn't been acknowledged: show support first, not music.
  final String? supportEventId;
}

class PlaylistInfo {
  PlaylistInfo({required this.id, required this.name, this.mood, this.coverEmoji, required this.trackCount, this.hasSong = false});
  final String id, name;
  final String? mood, coverEmoji;
  final int trackCount;
  /// Only when asked for one song: it is already in this playlist (the ✓ in Add to playlist).
  final bool hasSong;
  factory PlaylistInfo.fromJson(Map<String, dynamic> j) => PlaylistInfo(
        id: j['id'] as String, name: j['name'] as String, mood: j['mood'] as String?, coverEmoji: j['coverEmoji'] as String?,
        trackCount: (j['trackCount'] as num?)?.toInt() ?? 0, hasSong: j['hasSong'] == true);
}

/// One page of My Library.
class LibraryPage {
  LibraryPage(this.items, this.nextCursor, this.total);
  final List<Track> items;
  final String? nextCursor;
  final int total;
}

/// Names offered when making a playlist (nothing is made until the person picks or types one).
const playlistSuggestions = ['favorites', 'relaxing', 'sleep', 'happy', 'focus'];

class Starter {
  Starter({required this.key, required this.name, required this.nameBn, required this.emoji, required this.mood, required this.tracks});
  final String key, name, nameBn, emoji, mood;
  final List<Track> tracks;
}

class Playlists {
  Playlists(this.mine, this.starters);
  final List<PlaylistInfo> mine;
  final List<Starter> starters;
}

class PlaylistDetail {
  PlaylistDetail(this.info, this.tracks);
  final PlaylistInfo info;
  final List<Track> tracks;
}

class Insight {
  Insight(this.mood, this.helped, this.total);
  final String mood;
  final int helped, total;
}

/// The music endpoints, as plain JSON over the generated client's authenticated, refreshing transport.
class MusicRepo {
  MusicRepo(this._api);
  final Api _api;

  Future<dynamic> _call(String method, String path, {Map<String, String> query = const {}, Object? body}) async {
    final res = await _api.client.invokeAPI(path, method, [for (final e in query.entries) QueryParam(e.key, e.value)], body, {}, {}, body == null ? null : 'application/json');
    if (res.statusCode >= 400) throw ApiException(res.statusCode, res.body);
    if (res.statusCode == 204 || res.body.isEmpty) return null;
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  List<Track> _tracks(dynamic l) => [for (final t in (l as List)) Track.fromJson(t as Map<String, dynamic>)];

  Future<MoodInfo> moods() async {
    final j = await _call('GET', '/music/moods') as Map<String, dynamic>;
    return MoodInfo(j['suggested'] as String?, {for (final m in (j['moods'] as List)) (m as Map)['key'] as String: m['instrumental'] == true});
  }

  Future<Mix> mix(String mood, {bool? instrumental}) async {
    final j = await _call('GET', '/music/mix', query: {'mood': mood, if (instrumental != null) 'instrumental': '$instrumental'}) as Map<String, dynamic>;
    return Mix(
      mood: j['mood'] as String, instrumental: j['instrumental'] == true, fallback: j['source'] == 'fallback',
      tracks: _tracks(j['tracks']), supportEventId: (j['support'] as Map?)?['supportEventId'] as String?,
    );
  }

  ItemPage _page(dynamic j) {
    final m = j as Map;
    return ItemPage(
      [for (final x in (m['items'] as List)) Item.fromJson(x as Map<String, dynamic>)],
      m['nextCursor'] as String?,
      partial: m['partial'] == true,
      support: m['support'] == true,
    );
  }

  /// A home row or See all page: a category, or 'trending'.
  Future<ItemPage> rowPage(String id, {String? cursor, int limit = 20}) async => _page(await _call(
        'GET', id == 'trending' ? '/music/trending' : '/music/categories/$id/tracks',
        query: {if (cursor != null) 'cursor': cursor, 'limit': '$limit'},
      ));

  /// Search in the paged shape. [filter]: 'all', a category, or 'instrumental'.
  Future<ItemPage> searchPage(String q, {String? cursor, bool settled = false, String filter = 'all', int limit = 20}) async => _page(await _call('GET', '/music/search', query: {
        'q': q, 'cursor': cursor ?? '', 'limit': '$limit', 'settled': '$settled',
        if (filter == 'instrumental') 'instrumental': 'true' else if (filter != 'all') 'category': filter,
      }));

  /// Catalogue songs (by ref) as rows the player plays from, in order; gone ones are left out.
  Future<List<Track>> resolve(List<String> refs) async => _tracks(((await _call('POST', '/music/tracks/resolve', body: {'refs': refs})) as Map)['tracks']);
  /// A playable link for one song (never stored; it may expire — [expiresAt]).
  Future<({String url, DateTime? expiresAt})> playbackLink(String ref) async {
    final j = await _call('POST', '/music/tracks/${Uri.encodeComponent(ref)}/playback') as Map<String, dynamic>;
    final exp = j['expiresAt'] as String?;
    return (url: j['url'] as String, expiresAt: exp == null ? null : DateTime.tryParse(exp));
  }
  /// ♡ / remove by ref (PUT is safe to repeat).
  Future<void> setInLibrary(String ref, bool on) => _call(on ? 'PUT' : 'DELETE', '/music/library/${Uri.encodeComponent(ref)}');

  /// Just which songs are in My Library: the hearts on lists already on screen.
  Future<Set<String>> libraryRefs() async => {...(((await _call('GET', '/music/library/refs')) as Map)['refs'] as List).cast<String>()};

  /// A short summary of My Library and the playlists: when it changes, something was saved on another device.
  Future<String> changeMark() async {
    final both = await Future.wait([libraryRefs(), playlists()]);
    final refs = (both[0] as Set<String>).toList()..sort();
    final lists = [for (final p in (both[1] as Playlists).mine) '${p.id}|${p.name}|${p.trackCount}'];
    return jsonEncode([refs, lists]);
  }

  /// My Library: newest first or A–Z ("az"), with an optional filter.
  Future<LibraryPage> library({String sort = 'newest', String? q, String? cursor, int limit = 50}) async {
    final j = await _call('GET', '/music/library', query: {
      'sort': sort, 'limit': '$limit',
      if (q != null && q.isNotEmpty) 'q': q,
      if (cursor != null) 'cursor': cursor,
    }) as Map<String, dynamic>;
    return LibraryPage(_tracks(j['items']), j['nextCursor'] as String?, (j['total'] as num?)?.toInt() ?? 0);
  }

  Future<List<Track>> recent() async => _tracks(((await _call('GET', '/music/recent')) as Map)['items']);
  Future<void> recordRecent(String ref) => _call('POST', '/music/recent', body: {'ref': ref});
  Future<void> clearRecent() => _call('DELETE', '/music/recent');

  Future<List<Track>> search(String q) async => _tracks(((await _call('GET', '/music/search', query: {'q': q})) as Map)['tracks']);
  Future<List<Track>> favourites() async => _tracks(await _call('GET', '/music/favorites'));
  Future<void> setFavourite(Track t, bool on) => on ? _call('POST', '/music/favorites', body: {'trackId': t.id}) : _call('DELETE', '/music/favorites/${t.id}');
  Future<Track> addYoutube(String url) async => Track.fromJson(await _call('POST', '/music/youtube', body: {'url': url}) as Map<String, dynamic>);
  Future<void> opinion(Track t, String? opinion, {String? mood}) => _call('POST', '/music/tracks/${t.id}/opinion', body: {'opinion': opinion, if (mood != null) 'mood': mood});

  /// [ref]: a song — each playlist then says whether it already has it.
  Future<Playlists> playlists({String? ref}) async {
    final j = await _call('GET', '/music/playlists', query: {if (ref != null) 'ref': ref}) as Map<String, dynamic>;
    return Playlists(
      [for (final p in (j['playlists'] as List)) PlaylistInfo.fromJson(p as Map<String, dynamic>)],
      [
        for (final s in (j['starters'] as List))
          Starter(key: s['key'] as String, name: s['name'] as String, nameBn: s['nameBn'] as String, emoji: s['coverEmoji'] as String, mood: s['mood'] as String, tracks: _tracks(s['tracks'])),
      ],
    );
  }

  Future<PlaylistInfo> createPlaylist(String name, {String? fromStarter, List<String>? trackIds, String? mood, String? coverEmoji}) async =>
      PlaylistInfo.fromJson(await _call('POST', '/music/playlists', body: {
        'name': name,
        if (fromStarter != null) 'fromStarter': fromStarter,
        if (trackIds != null) 'trackIds': trackIds,
        if (mood != null) 'mood': mood,
        if (coverEmoji != null) 'coverEmoji': coverEmoji,
      }) as Map<String, dynamic>);

  Future<PlaylistDetail> playlist(String id) async {
    final j = await _call('GET', '/music/playlists/$id') as Map<String, dynamic>;
    return PlaylistDetail(PlaylistInfo.fromJson(j), _tracks(j['tracks']));
  }

  Future<void> renamePlaylist(String id, String name) => _call('PATCH', '/music/playlists/$id', body: {'name': name});
  Future<void> deletePlaylist(String id) => _call('DELETE', '/music/playlists/$id');
  Future<bool> addToPlaylist(String id, String trackId) async => ((await _call('POST', '/music/playlists/$id/items', body: {'trackId': trackId})) as Map?)?['added'] == true;
  Future<void> removeFromPlaylist(String id, String trackId) => _call('DELETE', '/music/playlists/$id/items/$trackId');
  /// Move one song to [index] (only its own row changes on the server).
  Future<void> moveItem(String id, String trackId, int index) => _call('PATCH', '/music/playlists/$id/items/$trackId/position', body: {'index': index});
  /// Undo a delete (possible for a day).
  Future<void> restorePlaylist(String id) => _call('POST', '/music/playlists/$id/restore');
  Future<void> reorder(String id, List<String> trackIds) => _call('PUT', '/music/playlists/$id/order', body: {'trackIds': trackIds});

  Future<String?> startSession(String mood, bool fallback) async => ((await _call('POST', '/music/sessions', body: {'mood': mood, 'fallback': fallback})) as Map?)?['id'] as String?;
  Future<void> updateSession(String id, {String? moodAfter, List<String>? trackIds, int? seconds, bool? ended}) => _call('PATCH', '/music/sessions/$id', body: {
        if (moodAfter != null) 'moodAfter': moodAfter,
        if (trackIds != null) 'trackIds': trackIds,
        if (seconds != null) 'seconds': seconds,
        if (ended != null) 'ended': ended,
      });

  Future<Insight?> insight() async {
    final i = ((await _call('GET', '/music/insights')) as Map)['insight'] as Map?;
    return i == null ? null : Insight(i['mood'] as String, (i['helped'] as num).toInt(), (i['total'] as num).toInt());
  }

  Future<void> deleteHistory() => _call('DELETE', '/music/history');
}

final musicRepoProvider = Provider<MusicRepo>((ref) => MusicRepo(ref.watch(apiProvider)));
final musicMoodsProvider = FutureProvider.autoDispose<MoodInfo>((ref) => ref.read(musicRepoProvider).moods());
final musicMixProvider = FutureProvider.autoDispose.family<Mix, (String, bool?)>((ref, k) => ref.read(musicRepoProvider).mix(k.$1, instrumental: k.$2));
final musicFavouritesProvider = FutureProvider.autoDispose<List<Track>>((ref) => ref.read(musicRepoProvider).favourites());
final musicPlaylistsProvider = FutureProvider.autoDispose<Playlists>((ref) => ref.read(musicRepoProvider).playlists());
final musicPlaylistProvider = FutureProvider.autoDispose.family<PlaylistDetail, String>((ref, id) => ref.read(musicRepoProvider).playlist(id));
final musicInsightProvider = FutureProvider.autoDispose<Insight?>((ref) => ref.read(musicRepoProvider).insight());
final musicRecentProvider = FutureProvider.autoDispose<List<Track>>((ref) => ref.read(musicRepoProvider).recent());
/// Which songs are in My Library (refs), for the hearts on search, category and home lists.
final musicLibraryRefsProvider = FutureProvider.autoDispose<Set<String>>((ref) => ref.read(musicRepoProvider).libraryRefs());
/// My Library's song count (the home shortcut).
final musicLibraryCountProvider = FutureProvider.autoDispose<int>((ref) async => (await ref.read(musicRepoProvider).library(limit: 1)).total);
/// The person's playlists, each marked if it already has this song.
final musicPlaylistsForProvider = FutureProvider.autoDispose.family<Playlists, String>((ref, songRef) => ref.read(musicRepoProvider).playlists(ref: songRef));
/// A home row's first ~10 songs (kept for a while: rows don't reload on every visit).
final musicRowProvider = FutureProvider.autoDispose.family<ItemPage, String>((ref, id) {
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 10), link.close);
  ref.onDispose(timer.cancel);
  return ref.read(musicRepoProvider).rowPage(id, limit: 10);
});

/// After any change, refresh every music list (favourite hearts, playlists, mixes).
void refreshMusic(WidgetRef ref) {
  syncMusic(ref);
  ref.invalidate(musicMixProvider);
}

/// Coming back to the app (or a change from another device): reload the personal lists — not the mix,
/// which would reshuffle under the person.
void syncMusic(WidgetRef ref) {
  ref.invalidate(musicFavouritesProvider);
  ref.invalidate(musicPlaylistsProvider);
  ref.invalidate(musicPlaylistProvider);
  ref.invalidate(musicPlaylistsForProvider);
  ref.invalidate(musicRecentProvider);
  ref.invalidate(musicLibraryCountProvider);
  ref.invalidate(musicLibraryRefsProvider);
  ref.read(musicLibraryVersionProvider.notifier).state++;
}

/// Bumped to make My Library's song list load again from the top.
final musicLibraryVersionProvider = StateProvider<int>((_) => 0);
