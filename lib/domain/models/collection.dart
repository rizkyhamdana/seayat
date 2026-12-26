import 'verse.dart';

enum Mood {
  sad('Sedih', 'Saat hati terasa berat', 'night', [
    '94:6',
    '39:53',
    '3:139',
    '93:3',
    '26:80',
    '65:7',
    '9:40',
    '70:5',
  ]),
  anxious('Cemas', 'Saat pikiran tak tenang', 'ocean', [
    '13:28',
    '2:286',
    '3:173',
    '20:25',
    '2:153',
    '112:2',
    '3:159',
    '40:60',
  ]),
  direction('Cari arah', 'Saat kehilangan arah', 'dawn', [
    '1:6',
    '94:8',
    '20:114',
    '96:1',
    '2:45',
    '51:56',
    '92:12',
    '2:216',
  ]),
  motivation('Semangat', 'Untuk melangkah lagi', 'light', [
    '53:39',
    '74:7',
    '55:60',
    '91:9',
    '3:134',
    '2:186',
    '49:10',
    '93:9',
  ]),
  gratitude('Syukur', 'Mensyukuri hari ini', 'ocean', [
    '55:13',
    '1:2',
    '108:1',
    '14:7',
    '2:152',
    '93:11',
    '78:9',
    '23:1',
  ]),
  tired('Lelah', 'Saat butuh istirahat', 'night', [
    '78:9',
    '2:286',
    '65:7',
    '2:45',
    '74:7',
  ]),
  healing('Patah hati', 'Memberi hati waktu', 'ocean', [
    '39:53',
    '94:6',
    '9:40',
    '93:3',
    '13:28',
  ]),
  happy('Bahagia', 'Merayakan hari ini', 'light', [
    '55:13',
    '108:1',
    '1:2',
    '14:7',
    '93:11',
  ]);

  final String label, title, scene;
  final List<String> ids;
  const Mood(this.label, this.title, this.scene, this.ids);
}

class VerseIndex {
  static final _marks = RegExp(
    r'[\u0640\u064b-\u065f\u0670\u06d6-\u06ed\s’\x27-]',
  );
  static String _normalize(String s) =>
      s.toLowerCase().replaceAll(_marks, '').replaceAll(RegExp('[أإآٱ]'), 'ا');
  final Map<String, Verse> _items;
  final Map<String, String> _keys;
  VerseIndex(List<Verse> items)
    : _items = {for (final v in items) v.id: v},
      _keys = {
        for (final v in items)
          v.id: _normalize(
            '${v.reference} ${v.text} ${v.shortText} ${v.arabic}',
          ),
      };
  List<Verse> find(Mood? mood, String query) {
    final q = _normalize(query);
    final ids = mood == null
        ? _items.keys
        : [
            ...mood.ids,
            ..._items.values
                .where((v) => !v.quran && v.moods.contains(mood.index))
                .map((v) => v.id),
          ];
    return ids
        .where(
          (id) =>
              _items.containsKey(id) &&
              (q.contains(':')
                  ? id == q || _items[id]!.name.endsWith(' $q')
                  : _keys[id]!.contains(q)),
        )
        .map((id) => _items[id]!)
        .toList();
  }
}
