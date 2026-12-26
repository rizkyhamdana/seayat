import 'verse.dart';

typedef WidgetStatus = ({bool linked, bool home, bool lock});

class Feed {
  static const labels = [
    'Al-Qur’an',
    'Alkitab',
    'Umum',
    'Filosofi',
    'Motivasi',
  ];
  static const hours = [24, 12, 6, 3];
  final int sources, moods, period;
  final bool english, hide;
  final ReferenceMode appRef, homeRef, lockRef;
  const Feed({
    this.appRef = ReferenceMode.full,
    this.homeRef = ReferenceMode.full,
    this.lockRef = ReferenceMode.full,

    this.sources = 1,
    this.moods = 0,
    this.period = 24,
    this.english = false,
    this.hide = false,
  });
  factory Feed.read(Map? j) {
    int valid(String k, int mask, int fallback) {
      final x = j?[k];
      return x is int && x > 0 && x <= mask ? x : fallback;
    }

    return Feed(
      appRef: ReferenceMode.read(j?['appRef']),
      homeRef: ReferenceMode.read(j?['homeRef']),
      lockRef: ReferenceMode.read(j?['lockRef']),

      sources: valid('sources', 31, 1),
      moods: valid('moods', 255, 0),
      period: hours.contains(j?['period']) ? j!['period'] : 24,
      english: j?['english'] == true,
      hide: j?['hide'] == true,
    );
  }
  Map<String, Object> get values => {
    'sources': sources,
    'appRef': appRef.name,
    'homeRef': homeRef.name,
    'lockRef': lockRef.name,

    'moods': moods,
    'period': period,
    'english': english,
    'hide': hide,
  };
  bool allows(int i) => sources & (1 << i) != 0;
  List<Verse> arrange(List<Verse> items, {bool filter = true}) {
    final bins = List.generate(5, (_) => <Verse>[]);
    for (final v in items) {
      if (allows(v.sourceCode) &&
          (!filter ||
              moods == 0 ||
              v.moods.any((i) => moods & (1 << i) != 0))) {
        bins[v.sourceCode].add(v.localize(english, hide, appRef));
      }
    }
    // Spread each source evenly over one cycle. Compare midpoints using integers
    // so Swift and Dart give tied positions exactly the same order.
    final slots = [
      for (final group in bins)
        for (final (i, v) in group.indexed) (2 * i + 1, group.length, v),
    ];
    slots.sort((a, b) {
      final cmp = (a.$1 * b.$2).compareTo(b.$1 * a.$2);
      return cmp != 0 ? cmp : a.$3.sourceCode.compareTo(b.$3.sourceCode);
    });
    return slots.map((slot) => slot.$3).toList(growable: false);
  }

  int slot(DateTime now) =>
      (DateTime.utc(
                now.year,
                now.month,
                now.day,
                now.hour - 5,
              ).difference(DateTime.utc(2026, 4, 6)).inHours /
              period)
          .floor();
  DateTime next(DateTime now) => DateTime(
    now.year,
    now.month,
    now.day,
    now.hour + period - (now.hour - 5) % period,
  );
}
