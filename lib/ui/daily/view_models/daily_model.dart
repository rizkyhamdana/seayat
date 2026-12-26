import '../../../domain/models/feed.dart';

import 'package:sela/domain/models/appearance.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/verse_repository.dart';
import '../../../domain/models/verse.dart';

class DailyModel extends ChangeNotifier {
  final VerseRepository _repo;
  final DateTime Function() clock;
  late DateTime _now;
  Timer? _timer;
  bool _closed = false, _busy = false;
  bool get busy => _busy;
  late Set<String> _ids;
  late List<Preset> _presets;
  List<Preset> get presets => List.unmodifiable(_presets);
  String get directory => _repo.directory;
  Future<String?> pickPhoto() async {
    String? result;
    final ok = await _write(() async {
      result = await _repo.pickPhoto();
    });
    return ok ? result : '';
  }

  Future<bool> changePreset(String name, {Preset? replacement}) =>
      _write(() async {
        final next = _presets.where((p) => p.name != name).toList();
        if (replacement != null) next.insert(0, replacement);
        await _repo.savePresets(next);
        if (!_closed) _presets = next;
      });
  late Appearance _style;
  Appearance get style => _style;
  Future<bool> apply(Appearance value, bool arabic) => _write(() async {
    await _repo.apply(value, arabic);
    if (!_closed) {
      _style = value;
      _arabic = arabic;
    }
  });
  Future<bool> export(
    Appearance value,
    bool plain, {
    Verse? verse,
    double position = .5,
  }) => _write(() => _repo.export(value, verse ?? today, plain, position));
  late bool _arabic;
  Future<WidgetStatus> widgetStatus() => _repo.widgetStatus();
  bool get linked => _repo.linked;
  bool get arabic => _arabic;
  DailyModel(this._repo, {this.clock = DateTime.now}) {
    feed = _repo.feed ?? const Feed();
    configured = _repo.feed != null;
    _history = _repo.history;
    _ids = _repo.saved;
    _style = _repo.style;
    _presets = _repo.presets;
    _arabic = _repo.arabic;
    _now = clock();
  }
  late Feed feed;
  late bool configured;
  late List<String> _history;
  late final catalog = [..._repo.verses, ..._repo.extras];
  List<Verse> get library => feed.arrange(catalog, filter: false);
  List<Verse> get history => [
    for (final id in _history)
      if (lookup('seayat://verse/$id') case final Verse v) v,
  ];
  List<String> recent(String id) => [
    id,
    ..._history.where((k) => k != id).take(39),
  ];
  Future<bool> configure(Feed next) => _write(() async {
    final items = next.arrange(catalog);
    final ids = recent(items[next.slot(clock()) % items.length].id);
    await _repo.preferences(next, ids);
    if (!_closed) {
      feed = next;
      configured = true;
      _history = ids;
      refresh();
    }
  });
  Future<void> viewed(Verse v) async {
    if (!configured || _history.firstOrNull == v.id) return;
    await _write(() async {
      final ids = recent(v.id);
      await _repo.preferences(feed, ids);
      if (!_closed) _history = ids;
    });
  }

  String get attribution => _repo.attribution;
  Future<bool> openTanzil() => _repo.openTanzil();
  Iterable<Verse> get _all => catalog.followedBy(_repo.legacy);
  Verse get today {
    final items = feed.arrange(catalog);
    return items[feed.slot(_now) % items.length];
  }

  bool contains(Verse v) => _ids.contains(v.id);
  List<Verse> get saved => _all
      .where(contains)
      .map((v) => v.localize(feed.english, feed.hide, feed.appRef))
      .toList();
  Verse? lookup(String? url) {
    final u = Uri.tryParse(url ?? '');
    if (u == null ||
        u.scheme != 'seayat' ||
        u.host != 'verse' ||
        u.pathSegments.length != 1) {
      return null;
    }
    return _all
        .where((v) => v.id == u.pathSegments.first)
        .firstOrNull
        ?.localize(feed.english, feed.hide, feed.appRef);
  }

  String get date {
    const days = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${days[_now.weekday - 1]}, ${_now.day} ${months[_now.month - 1]}';
  }

  void refresh() {
    _timer?.cancel();
    _now = clock();
    final next = feed.next(_now);
    _timer = Timer(next.difference(_now), refresh);
    notifyListeners();
  }

  Future<bool> _write(Future<void> Function() task) async {
    if (_closed || _busy) return false;
    _busy = true;
    notifyListeners();
    try {
      await task();
      return true;
    } on Exception {
      return false;
    } finally {
      _busy = false;
      if (!_closed) notifyListeners();
    }
  }

  Future<bool> toggle(Verse v) => _write(() async {
    final next = {..._ids};
    if (!next.add(v.id)) next.remove(v.id);
    await _repo.save(next);
    if (!_closed) _ids = next;
  });
  @override
  void dispose() {
    _closed = true;
    _timer?.cancel();
    super.dispose();
  }
}
