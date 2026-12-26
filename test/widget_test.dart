import 'package:sela/domain/models/feed.dart';
import 'package:sela/domain/models/collection.dart';
import 'package:sela/domain/models/appearance.dart';

import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sela/main.dart';
import 'package:sela/data/repositories/verse_repository.dart';
import 'package:sela/data/services/ios_store.dart';
import 'package:sela/ui/daily/view_models/daily_model.dart';
import 'package:sela/domain/models/verse.dart';

class Memory extends IosStore {
  final values = <String, dynamic>{
    'feed': {'sources': 1},
  };
  Completer<void>? pending;
  String? picked;
  Map<String, dynamic> syncStatus = {};
  @override
  Future<Map<String, dynamic>> widgetStatus() async => syncStatus;
  @override
  Future<String?> pickPhoto() async => picked;
  @override
  Future<Map<String, dynamic>> preferences() async => values;
  @override
  Future<void> write(String method, Object value) async {
    await pending?.future;
    if (method == 'feed' || method == 'presets' || method == 'export') {
      values[method] = value;
      return;
    }
    if (method == 'style') {
      values['style'] = value;
      values['arabic'] = (value as Map)['arabic'];
      return;
    }
    values[method == 'save' ? 'saved' : 'arabic'] = value;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('new and invalid Lock Screen settings use Minimal on both sides', () {
    for (final style in [
      const Appearance(),
      Appearance.read({}),
      Appearance.read({
        'lock': {'primary': 'invalid'},
      }),
    ]) {
      expect(style.lock.primary, LockStyle.minimal);
      expect(style.lock.secondary, LockStyle.minimal);
    }
  });
  test('05 local time, leap day and negative offsets', () {
    expect(dayIndex(DateTime(2026, 4, 6, 4, 59), 7), 6);
    expect(dayIndex(DateTime(2026, 4, 6, 5), 7), 0);
    expect(
      dayIndex(DateTime(2028, 3, 1, 5), 7),
      (dayIndex(DateTime(2028, 2, 29, 5), 7) + 1) % 7,
    );
  });
  test('catalog, deep links and saving across launches', () async {
    final store = Memory();
    final repo = await LocalVerses.load(store);
    final m = DailyModel(repo);
    expect(repo.verses.map((v) => v.id).toSet().length, 40);
    expect(m.lookup('seayat://verse/94:6')?.name, 'Al-Insyirah');
    expect(m.lookup('seayat://verse/10:0'), isNull);
    await m.toggle(m.lookup('seayat://verse/94:6')!);
    await m.apply(m.style, true);
    final loaded = await LocalVerses.load(store);
    expect(loaded.saved, contains('94:6'));
    expect(loaded.arabic, isTrue);
    m.dispose();
  });
  test('40 unique days across the cycle boundary and leap day', () async {
    final repo = await LocalVerses.load(Memory());
    final all = repo.verses;
    expect(all, hasLength(40));
    expect(all.map((v) => v.arabic).toSet().length, 40);
    expect(all.map((v) => v.text).toSet().length, 40);
    expect(
      all.every(
        (v) =>
            v.text.isNotEmpty &&
            v.shortText.length <= 80 &&
            v.arabic.isNotEmpty,
      ),
      isTrue,
    );
    expect(all.where((v) => v.excerpt), hasLength(19));
    for (final v in all) {
      expect(v.text, contains(v.shortText));
      expect(v.arabic, contains(v.shortArabic));
      expect(v.caption.contains('Penggalan'), v.excerpt);
    }
    expect(all.map((v) => v.id), isNot(contains('26:207')));
    for (final start in [
      DateTime.utc(2025, 1, 1),
      DateTime.utc(2026, 12, 24),
      DateTime.utc(2027, 12, 31),
    ]) {
      Verse at(int d, int h) =>
          all[dayIndex(
            DateTime.utc(start.year, start.month, start.day + d, h),
            all.length,
          )];
      final ids = <String>{};
      for (int d = 0; d < 40; d++) {
        expect(at(d, 4), at(d - 1, 5));
        expect(at(d, 5), at(d, 23));
        expect(ids.add(at(d, 5).id), isTrue);
      }
      expect(at(40, 5), at(0, 5));
    }
  });
  test('old bookmarks and short links survive the catalog upgrade', () async {
    final store = Memory();
    final ids = {'94:6', '112:2', '1:6', '93:5', '94:8', '1:3', '55:60'};
    store.values['saved'] = ids.toList();
    final m = DailyModel(await LocalVerses.load(store));
    expect(m.saved.map((v) => v.id).toSet(), ids);
    expect(m.lookup('seayat://verse/1:6')?.notes, isNotEmpty);
    expect(m.lookup('seayat://verse/93:5'), isNotNull);
    m.dispose();
  });
  test('reject duplicate writes and tolerate disposal during write', () async {
    final store = Memory()..pending = Completer();
    final m = DailyModel(await LocalVerses.load(store));
    final write = m.toggle(m.today);
    expect(await m.toggle(m.today), isFalse);
    m.dispose();
    store.pending!.complete();
    expect(await write, isTrue);
  });
  test('failure leaves choice unchanged and allows retry', () async {
    final store = Memory()..pending = Completer();
    final m = DailyModel(await LocalVerses.load(store));
    final write = m.apply(m.style, true);
    store.pending!.completeError(Exception());
    expect(await write, isFalse);
    expect(m.arabic, isFalse);
    expect(m.busy, isFalse);
    store.pending = null;
    expect(await m.apply(m.style, true), isTrue);
    m.dispose();
  });
  test('appearance is persisted and invalid values fall back', () async {
    final store = Memory();
    final model = DailyModel(await LocalVerses.load(store));
    const style = Appearance(
      scene: 3,
      face: 2,
      size: 2,
      script: 1,
      layout: 4,
      align: 2,
    );
    expect(await model.apply(style, true), isTrue);
    final repo = await LocalVerses.load(store);
    expect(repo.style.values, style.values);
    expect(repo.arabic, isTrue);
    expect(
      Appearance.read({'face': 42, 'scene': -1, 'size': 'x'}).values,
      const Appearance().values,
    );
    model.dispose();
  });
  test('presets keep photos and effects after reload, removing a preset keeps active style', () async {
    final store = Memory();
    final model = DailyModel(await LocalVerses.load(store));
    expect(await model.pickPhoto(), isNull);
    store.picked = '12345678-1111-2222-3333-123456789abc.jpg';
    final style = model.style.copy(
      photo: await model.pickPhoto(),
      brightness: -35,
      ink: 2,
      blur: 7,
      layout: 4,
    );
    expect(style.copy(scene: 1).photo, isEmpty);
    expect(await model.apply(style, false), isTrue);
    expect(
      await model.changePreset(
        'Pagi',
        replacement: Preset('Pagi', style, false),
      ),
      isTrue,
    );
    final loaded = DailyModel(await LocalVerses.load(store));
    expect(loaded.presets.single.style.values, style.values);
    expect(await loaded.changePreset('Pagi'), isTrue);
    expect(loaded.presets, isEmpty);
    expect(loaded.style.values, style.values);
    expect((await LocalVerses.load(store)).presets, isEmpty);
    model.dispose();
    loaded.dispose();
  });
  test('recreate missing widget image only for a linked container', () async {
    final store = Memory();
    store.values.addAll({'linked': false, 'needsImage': true});
    await LocalVerses.load(store);
    expect(store.values.containsKey('style'), isFalse);
    store.values['linked'] = true;
    await LocalVerses.load(store);
    expect(store.values['style'], containsPair('scene', 0));
  });
  test('reject invalid photo and clamp effect settings', () {
    final style = Appearance.read({
      'photo': '../secret.jpg',
      'brightness': 555,
      'blur': -1,
      'ink': 456,
    });
    expect(style.photo, isEmpty);
    expect(style.brightness, 80);
    expect(style.blur, 0);
    expect(style.ink, 0);
  });
  testWidgets('save and recall a named preset from the editor', (tester) async {
    final repo = await tester.runAsync(() => LocalVerses.load(Memory()));
    final m = DailyModel(repo!);
    await tester.pumpWidget(Seayat(m));
    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tap('Widget');
    await tap('Layar Utama');
    await tap('Malam');
    await tester.ensureVisible(find.bySemanticsLabel('Emas'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Emas'));
    await tester.pumpAndSettle();
    await tap('Preset');
    await tap('Simpan sebagai preset');
    await tester.enterText(find.byType(CupertinoTextField), 'Langit');
    await tap('Buat');
    expect(m.presets.single.style.ink, 2);
    await tap('Tema');
    await tap('Terang');
    await tap('Preset');
    await tester.ensureVisible(find.text('Langit'));
    await tester.pumpAndSettle();
    await tap('Langit');
    await tap('Simpan');
    expect(m.style.scene, 2);
    expect(m.style.ink, 2);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('daily reading, saved detail and widget settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = await tester.runAsync(() => LocalVerses.load(Memory()));
    final m = DailyModel(repo!, clock: () => DateTime(2026, 4, 6, 9));
    await tester.pumpWidget(Seayat(m));
    expect(find.text(m.today.shortText), findsOneWidget);
    await tester.ensureVisible(find.byIcon(CupertinoIcons.bookmark).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.bookmark).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tersimpan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(m.today.shortText));
    await tester.pumpAndSettle();
    expect(find.text('BACA AYAT'), findsOneWidget);
    await tester.tap(find.byIcon(CupertinoIcons.info_circle));
    await tester.pumpAndSettle();
    expect(find.textContaining('QuranEnc.com'), findsOneWidget);
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.chevron_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Widget'));
    await tester.pumpAndSettle();
    for (final name in [
      'Layar Utama',
      'Terang',
      'Laut',
      'Malam',
      'Gunung',
      'Huruf',
      'Avenir',
      'Al Nile',
      'Layar Kunci',
    ]) {
      expect(find.text(name), findsOneWidget);
      await tester.ensureVisible(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }
    await tester.pumpAndSettle();
    expect(find.text(m.today.shortArabic), findsOneWidget);
    expect(find.text(m.today.shortText), findsOneWidget);
    expect(find.text('Pratinjau gaya Minimal'), findsOneWidget);
    expect(find.text('Cara mengatur widget'), findsOneWidget);
    expect(find.text('Ketuk widget yang terpasang'), findsOneWidget);
    for (final label in [
      'Simpan',
      'Kembalikan gaya awal',
      'Gaya widget',
      'Bentuk widget',
      'Huruf',
    ]) {
      expect(find.text(label), findsNothing);
    }
    await tester.tap(find.text('Layar Utama'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(m.style.script, 2);
    expect(m.style.face, 3);
    await tester.pumpWidget(const SizedBox());
  });

  test('notes cover all verses and all mood references resolve', () async {
    final repo = await LocalVerses.load(Memory());
    final index = VerseIndex(repo.verses);
    for (final v in repo.verses.followedBy(repo.legacy)) {
      final line = v.passage.singleWhere((line) => line.id == v.id);
      expect(line.arabic, v.arabic);
      expect(line.text, v.text);
      expect(v.passage.length, inInclusiveRange(2, 3));
      expect(v.contextNote.trim(), isNotEmpty);
      expect(v.prompt, endsWith('?'));
    }
    for (final mood in Mood.values) {
      expect(
        index.find(mood, '').map((v) => v.id).toSet(),
        hasLength(mood.ids.length),
      );
    }
    expect(index.find(null, '94:6').single.id, '94:6');
    expect(index.find(null, 'al insyirah').map((v) => v.id), contains('94:6'));
    expect(index.find(null, 'العسر').map((v) => v.id), contains('94:6'));
    expect(index.find(Mood.sad, '53:39'), isEmpty);
  });
  testWidgets(
    'choose a mood, read context and export that verse independently',
    (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = Memory();
      final repo = await tester.runAsync(() => LocalVerses.load(store));
      final model = DailyModel(repo!);
      final today = model.today;
      final verse = model.lookup('seayat://verse/94:6')!;
      await tester.pumpWidget(Seayat(model));
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Jelajahi'));
      await tap(find.text('Sedih'));
      expect(find.text('8 ayat'), findsOneWidget);
      await tap(find.text(verse.reference));
      expect(find.text(verse.contextNote), findsOneWidget);
      expect(find.text(verse.prompt), findsOneWidget);
      await tap(find.textContaining('Baca rangkaian'));
      expect(find.text('QS. 94:5'), findsOneWidget);
      expect(find.text('Ayat pilihan · 94:6'), findsOneWidget);
      await tap(find.byType(CupertinoNavigationBarBackButton));
      await tap(find.byIcon(CupertinoIcons.photo));
      await tap(find.text('Bawah'));
      await tap(find.text('Malam'));
      await tap(find.byIcon(CupertinoIcons.share).first);
      expect(
        store.values['export'],
        containsPair('reference', verse.reference),
      );
      expect(store.values['export'], containsPair('position', .68));
      expect(store.values['export'], containsPair('scene', 2));
      expect(model.style.scene, 0);
      expect(model.today, today);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'search survives a tab change, empty results and empty bookmarks offer recovery',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = await tester.runAsync(() => LocalVerses.load(Memory()));
      await tester.pumpWidget(Seayat(DailyModel(repo!)));
      Future<void> tap(String name) async {
        final f = find.text(name);
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap('Tersimpan');
      await tap('Jelajahi bacaan');
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pumpAndSettle();
      expect(find.text('Hari ini'), findsNothing);
      await tester.enterText(find.byType(CupertinoSearchTextField), '94:6');
      await tester.pumpAndSettle();
      expect(find.text('40 ayat'), findsNothing);
      expect(find.byType(CupertinoSearchTextField), findsOneWidget);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tap('Hari ini');
      await tap('Jelajahi');
      expect(find.text('1 ayat'), findsOneWidget);
      await tester.enterText(find.byType(CupertinoSearchTextField), 'zzzu');
      await tester.pumpAndSettle();
      await tap('Lihat semua bacaan');
      expect(find.text('40 ayat'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'large type and narrow editor keep navigation and draft readable',
    (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repo = await tester.runAsync(() => LocalVerses.load(Memory()));
      await tester.pumpWidget(Seayat(DailyModel(repo!)));
      Future<void> tap(String name) async {
        final f = find.text(name);
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap('Jelajahi');
      await tap('Cemas');
      await tap('Widget');
      await tap('Layar Utama');
      await tap('Laut');
      await tap('Huruf');
      await tap('Hari ini');
      await tap('Widget');
      expect(find.text('Terjemahan'), findsOneWidget);
      await tap('Preset');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'tapping a quotation reveals full text and a previous bookmark still opens',
    (tester) async {
      final repo = await tester.runAsync(() => LocalVerses.load(Memory()));
      final v = repo!.verses.firstWhere((v) => v.id == '13:28');
      final model = DailyModel(
        repo,
        clock: () => DateTime(2026, 4, 6 + repo.verses.indexOf(v), 9),
      );
      expect(model.lookup('seayat://verse/26:207'), isNotNull);
      await tester.pumpWidget(Seayat(model));
      expect(find.text(v.caption), findsOneWidget);
      expect(find.text(v.shortText), findsOneWidget);
      await tester.ensureVisible(find.text('Baca ayat lengkap'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Baca ayat lengkap'));
      await tester.pumpAndSettle();
      expect(find.text(v.text), findsOneWidget);
      expect(find.text(v.arabic), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test(
    'all source and mood combinations have a complete unique cycle',
    () async {
      final m = DailyModel(await LocalVerses.load(Memory()));
      for (int mask = 1; mask < 32; mask++) {
        for (final moods in [0, 1, 2, 4, 8, 16, 32, 64, 128, 255]) {
          final f = Feed(sources: mask, moods: moods);
          final sequence = f.arrange(m.catalog);
          expect(sequence, isNotEmpty);
          expect(sequence.map((v) => v.id).toSet().length, sequence.length);
          expect(
            sequence.every(
              (v) =>
                  f.allows(v.sourceCode) &&
                  (moods == 0 || v.moods.any((i) => moods & (1 << i) != 0)),
            ),
            isTrue,
          );
          expect(sequence.map((v) => v.sourceCode).toSet(), {
            for (int i = 0; i < 5; i++)
              if (f.allows(i)) i,
          });
        }
      }
      for (final h in Feed.hours) {
        final f = Feed(period: h);
        final start = DateTime(2026, 12, 25, 5);
        expect(
          f.slot(start),
          f.slot(start.subtract(const Duration(minutes: 1))) + 1,
        );
        expect(f.next(start), DateTime(2026, 12, 25, 5 + h));
      }
      m.dispose();
    },
  );
  test(
    'preferences, hidden sources and visited readings survive restart',
    () async {
      final store = Memory();
      final m = DailyModel(await LocalVerses.load(store));
      expect(
        await m.configure(
          const Feed(
            sources: 6,
            moods: 2,
            period: 6,
            english: true,
            hide: true,
          ),
        ),
        isTrue,
      );
      final picks = m.feed.arrange(m.catalog);
      expect(picks.length, 4);
      expect(picks.first.caption, contains('Alkitab'));
      expect(picks[1].caption, isEmpty);
      expect(picks[1].shortText, picks[1].en);
      await m.viewed(picks.last);
      await m.toggle(picks.last);
      m.dispose();
      final reload = DailyModel(await LocalVerses.load(store));
      expect(reload.history.first.id, picks.last.id);
      expect(reload.saved.first.id, picks.last.id);
      expect(reload.feed.period, 6);
      reload.dispose();
    },
  );
  test(
    'reference modes are independent and do not alter IDs or reading order',
    () async {
      final store = Memory();
      final model = DailyModel(await LocalVerses.load(store));
      expect(Feed.read({'lockRef': 'invalid'}).lockRef, ReferenceMode.full);
      for (final app in ReferenceMode.values) {
        for (final home in ReferenceMode.values) {
          for (final lock in ReferenceMode.values) {
            final f = Feed.read(
              Feed(appRef: app, homeRef: home, lockRef: lock).values,
            );
            expect([f.appRef, f.homeRef, f.lockRef], [app, home, lock]);
          }
        }
      }
      final original = model.today.id;
      expect(
        await model.configure(
          const Feed(
            appRef: ReferenceMode.hidden,
            homeRef: ReferenceMode.compact,
          ),
        ),
        isTrue,
      );
      model.dispose();
      final reload = DailyModel(await LocalVerses.load(store));
      expect(reload.today.id, original);
      final v = reload.lookup('seayat://verse/94:6')!;
      expect(v.caption, isEmpty);
      expect(v.captionFor(reload.feed.homeRef), 'QS. 94:6');
      expect(v.captionFor(reload.feed.lockRef), 'QS. Al-Insyirah 94:6');
      expect(v.reference, 'QS. Al-Insyirah 94:6');
      for (final item in reload.catalog) {
        expect(item.captionFor(ReferenceMode.hidden), isEmpty);
        expect(item.captionFor(ReferenceMode.full), contains(item.name));
        expect(
          item.captionFor(ReferenceMode.compact),
          item.quran
              ? (item.excerpt ? 'Penggalan · QS. ' : 'QS. ') + item.id
              : item.name,
        );
      }
      reload.dispose();
    },
  );
  testWidgets('choose different reference modes and save them together', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = Memory()..values.clear();
    final repo = await tester.runAsync(() => LocalVerses.load(store));
    final m = DailyModel(repo!);
    await tester.pumpWidget(Seayat(m));
    await tester.drag(find.byType(ListView).first, const Offset(0, -950));
    await tester.pumpAndSettle();
    for (final f in [
      find.text('Sembunyikan').first,
      find.text('Ringkas').at(1),
      find.text('Mulai · 40 bacaan'),
    ]) {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }
    expect(m.feed.appRef, ReferenceMode.hidden);
    expect(m.feed.homeRef, ReferenceMode.compact);
    expect(m.feed.lockRef, ReferenceMode.full);
    expect(find.text(m.today.shortText), findsOneWidget);
    expect(find.text(m.today.reference), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('sync reads are reported separately and can be rechecked', (
    tester,
  ) async {
    final store = Memory();
    store.syncStatus = {'linked': true, 'home': true, 'lock': false};
    final repo = await tester.runAsync(() => LocalVerses.load(store));
    await tester.pumpWidget(Seayat(DailyModel(repo!)));
    await tester.tap(find.bySemanticsLabel('Preferensi').first);
    await tester.pumpAndSettle();
    expect(find.text('Layar Utama · Sudah dibaca'), findsOneWidget);
    expect(find.text('Layar Kunci · Menunggu widget'), findsOneWidget);
    store.syncStatus['lock'] = true;
    await tester.tap(find.text('Cek lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Layar Kunci · Sudah dibaca'), findsOneWidget);
    store.syncStatus = {'linked': false};
    await tester.tap(find.text('Cek lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Akses bersama belum tersedia'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('first run combines readings and saves a mood', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = Memory()..values.clear();
    final repo = await tester.runAsync(() => LocalVerses.load(store));
    final m = DailyModel(repo!);
    await tester.pumpWidget(Seayat(m));
    Future<void> tap(String label) async {
      final f = find.text(label);
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap('Al-Qur’an');
    expect(find.text('Pilih sumber bacaan'), findsOneWidget);
    await tap('Alkitab');
    await tap('Umum');
    await tap('Cemas');
    await tap('Mulai · 4 bacaan');
    expect(m.feed.sources, 6);
    expect(m.feed.moods, 2);
    expect(find.text(m.today.shortText), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
