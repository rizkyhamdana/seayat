import '../../domain/models/feed.dart';

import 'package:sela/domain/models/appearance.dart';

import '../../domain/models/verse.dart';
import '../services/ios_store.dart';

abstract interface class VerseRepository {
  List<Verse> get verses;
  List<Verse> get extras;
  Feed? get feed;
  List<String> get history;
  Future<void> preferences(Feed feed, List<String> history);
  List<Verse> get legacy;
  String get attribution;
  Future<bool> openTanzil();
  Set<String> get saved;
  bool get arabic;
  bool get linked;
  Future<WidgetStatus> widgetStatus();
  Appearance get style;
  String get directory;
  List<Preset> get presets;
  Future<String?> pickPhoto();
  Future<void> savePresets(List<Preset> presets);
  Future<void> apply(Appearance value, bool arabic);
  Future<void> export(
    Appearance value,
    Verse verse,
    bool plain,
    double position,
  );
  Future<void> save(Set<String> ids);
}

class LocalVerses implements VerseRepository {
  final IosStore _store;
  @override
  final List<Verse> verses;
  @override
  final List<Verse> legacy;
  @override
  final List<Verse> extras;
  @override
  final Feed? feed;
  @override
  final List<String> history;
  @override
  Future<void> preferences(Feed feed, List<String> history) =>
      _store.write('feed', {...feed.values, 'history': history});
  @override
  final String attribution;
  @override
  Future<bool> openTanzil() => _store.openTanzil();
  @override
  final Set<String> saved;
  @override
  final bool arabic;
  @override
  final bool linked;
  @override
  Future<WidgetStatus> widgetStatus() async {
    final status = await _store.widgetStatus();
    return (
      linked: status['linked'] == true,
      home: status['home'] == true,
      lock: status['lock'] == true,
    );
  }

  @override
  final Appearance style;
  @override
  final String directory;
  @override
  final List<Preset> presets;
  @override
  Future<String?> pickPhoto() => _store.pickPhoto();
  @override
  Future<void> savePresets(List<Preset> presets) =>
      _store.write("presets", presets.map((p) => p.values).toList());
  @override
  Future<void> apply(Appearance value, bool arabic) =>
      _store.write('style', {...value.values, 'arabic': arabic});
  @override
  Future<void> export(
    Appearance value,
    Verse verse,
    bool plain,
    double position,
  ) => _store.write('export', {
    ...value.values,
    'plain': plain,
    'position': position,
    'text': verse.shortText,
    'arabicText': verse.shortArabic,
    'reference': verse.caption,
  });
  LocalVerses._(
    this._store,
    this.verses,
    this.legacy,
    this.extras,
    this.feed,
    this.history,
    this.attribution,
    this.saved,
    this.arabic,
    this.linked,
    this.style,
    this.directory,
    this.presets,
  );
  static Future<LocalVerses> load(IosStore store) async {
    final catalog = await store.catalog();
    final study = await store.study();
    List<Verse> read(String key) => (catalog[key] as List)
        .map((j) => Verse.fromJson(j, study[j['id']]))
        .toList(growable: false);
    final prefs = await store.preferences();
    final repo = LocalVerses._(
      store,
      read('verses'),
      read('legacy'),
      (catalog['extras'] as List)
          .map(
            (j) =>
                Verse.fromJson(j, {'passage': [], 'context': '', 'prompt': ''}),
          )
          .toList(),
      prefs['feed'] is Map ? Feed.read(prefs['feed']) : null,
      List<String>.from(prefs['feed']?['history'] ?? []),
      "${catalog['source']}\n\n${catalog['notice']}",
      Set<String>.from(prefs['saved'] ?? []),
      prefs['arabic'] ?? false,
      prefs['linked'] ?? false,
      Appearance.read(prefs['style']),
      prefs['directory'] ?? '',
      (prefs['presets'] as List? ?? [])
          .whereType<Map>()
          .where((e) => e['name'] is String)
          .map(
            (e) => Preset(e['name'], Appearance.read(e), e['arabic'] == true),
          )
          .toList(),
    );
    // Rebuild a missing shared thumbnail before the editor can issue newer writes.
    final previous = prefs['style'];
    if (repo.linked &&
        (prefs['needsImage'] == true ||
            (previous is Map && previous['lock'] == null))) {
      try {
        await repo.apply(repo.style, repo.arabic);
      } on Exception {
        // Keep offline reading available even when the shared folder is unavailable.
      }
    }
    return repo;
  }

  @override
  Future<void> save(Set<String> ids) => _store.write('save', ids.toList());
}
