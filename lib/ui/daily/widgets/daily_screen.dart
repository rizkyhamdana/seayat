import 'preferences.dart';
import 'discover.dart';

import 'package:sela/domain/models/appearance.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/verse.dart';
import '../../core/ui/dawn.dart';
import '../view_models/daily_model.dart';
import 'widget_settings.dart';

class DailyScreen extends StatefulWidget {
  final DailyModel model;
  final Verse? detail;
  const DailyScreen(this.model, {super.key, this.detail});
  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  int tab = 0;
  bool history = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && model.configured) {
        model.viewed(widget.detail ?? model.today);
      }
    });
  }

  final visited = <int>{0};
  void selectTab(int next) {
    FocusScope.of(context).unfocus();
    setState(() {
      visited.add(next);
      tab = next;
    });
  }

  DailyModel get model => widget.model;
  void sources() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (c) => CupertinoPageScaffold(
          navigationBar: CupertinoNavigationBar(
            automaticallyImplyLeading: false,
            middle: const Text('Sumber bacaan'),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.pop(c),
              child: const Text('Tutup'),
            ),
          ),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Seayat: Daily Quotes',
                  style: TextStyle(fontFamily: 'Georgia', fontSize: 26),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Bacaan pilihanmu berganti mulai pukul 05.00 waktu setempat. Kutipan umum, filosofi, dan motivasi ditulis untuk Seayat.',
                  style: TextStyle(height: 1.5),
                ),
                for (final item in [
                  (
                    'Teks dan terjemahan',
                    'Teks Arab Utsmani dari Tanzil Project dan terjemahan Kementerian Agama RI dari QuranEnc.com dihimpun melalui Quran JSON (quran-json.risanb.com).',
                  ),
                  (
                    'Konteks dan renungan',
                    'Catatan Seayat merujuk pada Tafsir Kemenag melalui EQuran.id. Ayat yang berkaitan dapat berbagi catatan. Pertanyaan renungan disusun oleh Seayat.',
                  ),
                  (
                    'Privasi',
                    'Bacaan, foto, dan preferensi diproses di perangkat. Saat kamu membuka tautan atau berbagi gambar, layanan yang kamu pilih akan digunakan.',
                  ),
                  (
                    'Bahasa dan Alkitab',
                    'Bacaan Alkitab memakai Bible in Basic English (BBE). Teks Alkitab Indonesia dan kutipan Al-Qur’an Inggris adalah terjemahan Seayat. Teks lengkap Al-Qur’an tersedia dalam bahasa Arab dan Indonesia.',
                  ),
                  ('Lisensi', model.attribution),
                ]) ...[
                  const SizedBox(height: 22),
                  Text(
                    item.$1,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.$2,
                    style: const TextStyle(
                      height: 1.45,
                      color: Color(0xff39575b),
                    ),
                  ),
                  if (item.$1 == 'Teks dan terjemahan')
                    CupertinoButton(
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.zero,
                      onPressed: () async {
                        final ok = await model.openTanzil();
                        if (c.mounted && !ok) {
                          notice(
                            c,
                            'Kunjungi https://tanzil.net untuk melihat sumber teks Arab.',
                          );
                        }
                      },
                      child: const Text('Buka Tanzil.net ↗'),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void open(Verse v) => Navigator.pushNamed(context, 'seayat://verse/${v.id}');
  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return CupertinoPageScaffold(
      backgroundColor: paper,
      child: ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          if (!model.configured && widget.detail == null) {
            return ReadingPreferences(model, first: true);
          }
          final style = model.style;
          final ink = Color(style.color);
          final accent = style.light ? const Color(0xff825023) : sand;
          final detail = widget.detail != null;
          final compact = MediaQuery.sizeOf(context).height < 730;
          final dense = detail || compact;
          final verse = widget.detail ?? model.today;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: tab == 0 && !style.light
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Stack(
              children: [
                if (tab == 0) ...[
                  Positioned.fill(child: Dawn(style, model.directory)),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            for (final a in [
                              0.12,
                              style.photo.isEmpty && style.ink == 0 ? .12 : .38,
                              .04,
                              .26,
                            ])
                              (style.light
                                      ? CupertinoColors.white
                                      : CupertinoColors.black)
                                  .withValues(alpha: a),
                          ],
                          stops: const [0, .4, .78, 1],
                        ),
                      ),
                    ),
                  ),
                ],
                SafeArea(
                  child: Column(
                    children: [
                      if (tab == 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 17,
                            vertical: 4,
                          ),
                          child: Row(
                            children: [
                              if (detail)
                                action(
                                  CupertinoIcons.chevron_back,
                                  'Kembali',
                                  () => Navigator.pop(context),
                                ),
                              if (!detail)
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: Text(
                                        'Seayat',
                                        style: TextStyle(
                                          fontFamily: 'Georgia',
                                          fontStyle: FontStyle.italic,
                                          letterSpacing: -1,
                                          fontSize: 30,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (detail)
                                Expanded(
                                  child: Text(
                                    verse.quran || verse.bible
                                        ? 'BACA AYAT'
                                        : 'BACA KUTIPAN',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: ink,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),
                              if (detail)
                                action(
                                  CupertinoIcons.info_circle,
                                  'Sumber bacaan',
                                  sources,
                                ),
                              if (!detail) ...[
                                action(
                                  CupertinoIcons.slider_horizontal_3,
                                  'Preferensi',
                                  () => Navigator.of(context).push(
                                    CupertinoPageRoute<void>(
                                      builder: (_) => ReadingPreferences(model),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                action(
                                  CupertinoIcons.square_grid_2x2,
                                  'Atur widget',
                                  () => selectTab(3),
                                ),
                              ],
                            ],
                          ),
                        ),
                      Expanded(
                        child: IndexedStack(
                          index: tab,
                          sizing: StackFit.expand,
                          children: [
                            if (tab != 0)
                              const SizedBox.shrink()
                            else
                              LayoutBuilder(
                                builder: (context, c) => SingleChildScrollView(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: c.maxHeight,
                                    ),
                                    child: Align(
                                      alignment: detail
                                          ? Alignment.topCenter
                                          : const Alignment(0, -.29),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: dense ? 6 : 14,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (!detail)
                                              Text(
                                                model.date.toUpperCase(),
                                                style: TextStyle(
                                                  color: accent,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: 2,
                                                ),
                                              ),
                                            if (!detail)
                                              SizedBox(
                                                height: compact ? 14 : 28,
                                              ),
                                            GestureDetector(
                                              onTap: detail
                                                  ? null
                                                  : () => open(verse),
                                              behavior: HitTestBehavior.opaque,
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  if (verse.quran)
                                                    SizedBox(
                                                      width: double.infinity,
                                                      child: Text(
                                                        detail
                                                            ? verse.arabic
                                                            : verse.shortArabic,
                                                        textDirection:
                                                            TextDirection.rtl,
                                                        textAlign: [
                                                          TextAlign.left,
                                                          TextAlign.center,
                                                          TextAlign.right,
                                                        ][style.align],
                                                        style: TextStyle(
                                                          fontFamily:
                                                              Appearance
                                                                  .scripts[style
                                                                  .script],
                                                          height: 1.65,
                                                          fontSize:
                                                              (compact
                                                                  ? 27
                                                                  : detail
                                                                  ? 31
                                                                  : 34) *
                                                              style.scale,
                                                          color: ink,
                                                        ),
                                                      ),
                                                    )
                                                  else
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            vertical: 12,
                                                          ),
                                                      child: Text(
                                                        '“',
                                                        style: TextStyle(
                                                          fontFamily: 'Georgia',
                                                          fontSize: 72,
                                                          height: .8,
                                                          color: accent,
                                                        ),
                                                      ),
                                                    ),
                                                  SizedBox(
                                                    height: dense ? 8 : 16,
                                                  ),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      SizedBox(
                                                        width: 32,
                                                        height: .5,
                                                        child: ColoredBox(
                                                          color: accent
                                                              .withValues(
                                                                alpha: .5,
                                                              ),
                                                        ),
                                                      ),
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 10,
                                                            ),
                                                        child: Icon(
                                                          CupertinoIcons
                                                              .sparkles,
                                                          color: accent,
                                                          size: 13,
                                                        ),
                                                      ),
                                                      SizedBox(
                                                        width: 32,
                                                        height: .5,
                                                        child: ColoredBox(
                                                          color: accent
                                                              .withValues(
                                                                alpha: .5,
                                                              ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  SizedBox(
                                                    height: dense ? 8 : 16,
                                                  ),
                                                  SizedBox(
                                                    width: double.infinity,
                                                    child: Text(
                                                      detail
                                                          ? verse.text
                                                          : verse.shortText,
                                                      textAlign: [
                                                        TextAlign.left,
                                                        TextAlign.center,
                                                        TextAlign.right,
                                                      ][style.align],
                                                      style: TextStyle(
                                                        fontFamily: Appearance
                                                            .faces[style.face],
                                                        fontSize:
                                                            (compact
                                                                ? 20
                                                                : detail
                                                                ? 22
                                                                : 25) *
                                                            style.scale,
                                                        color: ink,
                                                        height: 1.32,
                                                      ),
                                                    ),
                                                  ),
                                                  if (detail ||
                                                      verse.caption.isNotEmpty)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            top: 14,
                                                            bottom: 18,
                                                          ),
                                                      child: Text(
                                                        detail
                                                            ? verse.reference
                                                            : verse.caption,
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: TextStyle(
                                                          color: accent,
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                action(
                                                  model.contains(verse)
                                                      ? CupertinoIcons
                                                            .bookmark_fill
                                                      : CupertinoIcons.bookmark,
                                                  model.contains(verse)
                                                      ? 'Hapus dari tersimpan'
                                                      : 'Simpan',
                                                  model.busy
                                                      ? null
                                                      : () async {
                                                          final ok = await model
                                                              .toggle(verse);
                                                          if (!ok &&
                                                              context.mounted) {
                                                            notice(
                                                              context,
                                                              'Perubahan belum tersimpan. Coba lagi.',
                                                            );
                                                          }
                                                        },
                                                ),
                                                const SizedBox(width: 14),
                                                action(CupertinoIcons.doc_on_doc, 'Salin', () async {
                                                  await Clipboard.setData(
                                                    ClipboardData(
                                                      text:
                                                          '${verse.arabic}\n${verse.text}\n${verse.reference}',
                                                    ),
                                                  );
                                                  if (context.mounted) {
                                                    notice(
                                                      context,
                                                      'Bacaan telah disalin.',
                                                    );
                                                  }
                                                }),
                                                const SizedBox(width: 14),
                                                action(
                                                  CupertinoIcons.photo,
                                                  'Buat wallpaper',
                                                  () => Navigator.of(context).push(
                                                    CupertinoPageRoute<void>(
                                                      builder: (_) =>
                                                          AnnotatedRegion<
                                                            SystemUiOverlayStyle
                                                          >(
                                                            value:
                                                                SystemUiOverlayStyle
                                                                    .dark,
                                                            child: CupertinoPageScaffold(
                                                              backgroundColor:
                                                                  paper,
                                                              child: SafeArea(
                                                                child: ListenableBuilder(
                                                                  listenable:
                                                                      model,
                                                                  builder: (_, _) =>
                                                                      WidgetSettings(
                                                                        model,
                                                                        poster:
                                                                            verse,
                                                                      ),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (detail) ...[
                                              ReadingNote(verse),
                                              if (verse.notes != null)
                                                CupertinoButton(
                                                  onPressed: () => notice(
                                                    context,
                                                    verse.notes!,
                                                  ),
                                                  child: Text(
                                                    'Catatan terjemahan',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: ink,
                                                    ),
                                                  ),
                                                ),
                                            ] else
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 20,
                                                ),
                                                child: CupertinoButton(
                                                  color: style.light
                                                      ? forest
                                                      : pearl,
                                                  borderRadius:
                                                      BorderRadius.circular(32),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 22,
                                                        vertical: 13,
                                                      ),
                                                  onPressed: () => open(verse),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          verse.excerpt
                                                              ? 'Baca ayat lengkap'
                                                              : 'Baca renungan',
                                                          style: TextStyle(
                                                            color: style.light
                                                                ? pearl
                                                                : forest,
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Icon(
                                                        CupertinoIcons
                                                            .chevron_forward,
                                                        size: 15,
                                                        color: style.light
                                                            ? pearl
                                                            : forest,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (visited.contains(1))
                              Discover(
                                model.library,
                                open,
                                key: ValueKey(
                                  model.feed.appRef.index * 128 +
                                      model.feed.sources * 4 +
                                      (model.feed.english ? 1 : 0) +
                                      (model.feed.hide ? 2 : 0),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            if (tab == 2)
                              savedList()
                            else
                              const SizedBox.shrink(),
                            if (visited.contains(3))
                              WidgetSettings(model)
                            else
                              const SizedBox.shrink(),
                          ],
                        ),
                      ),
                      if (!detail && !keyboard) navigation(),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget action(IconData icon, String label, VoidCallback? press) => Glass(
    dark: !model.style.light,
    child: CupertinoButton(
      onPressed: press,
      padding: const EdgeInsets.all(12),
      child: Icon(
        icon,
        color: model.style.light ? forest : pearl,
        semanticLabel: label,
        size: 21,
      ),
    ),
  );
  Widget savedList() {
    final verses = history ? model.history : model.saved;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      itemCount: 1 + verses.length,
      itemBuilder: (context, i) {
        if (i > 0) {
          return VerseRow(verses[i - 1], open, showArabic: true);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Tersimpan', style: heading),
            const SizedBox(height: 14),
            CupertinoSlidingSegmentedControl<int>(
              groupValue: history ? 1 : 0,
              children: const {0: Text('Favorit'), 1: Text('Riwayat')},
              onValueChanged: (i) => setState(() => history = i == 1),
            ),
            const SizedBox(height: 16),
            if (verses.isEmpty) ...[
              const SceneBanner('ocean', 'TERSIMPAN', 'Untuk dibaca kembali'),
              const SizedBox(height: 40),
              const Icon(CupertinoIcons.bookmark, size: 38, color: forest),
              const SizedBox(height: 16),
              const Text(
                'Belum ada bacaan',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 21),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 8, 24, 22),
                child: Text(
                  'Ketuk ikon penanda pada bacaan favoritmu untuk menyimpannya di sini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.45, color: Color(0xff486264)),
                ),
              ),
              Center(
                child: CupertinoButton.filled(
                  onPressed: () => selectTab(1),
                  child: const Text('Jelajahi bacaan'),
                ),
              ),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  '${verses.length} bacaan',
                  style: const TextStyle(color: Color(0xff486264)),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget navigation() {
    final dark = tab == 0 && !model.style.light;
    final ink = dark ? pearl : forest;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
      child: Glass(
        dark: dark,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Row(
            children: [
              for (final (i, item) in [
                (CupertinoIcons.sun_max, 'Hari ini'),
                (CupertinoIcons.compass, 'Jelajahi'),
                (CupertinoIcons.bookmark, 'Tersimpan'),
                (CupertinoIcons.square_grid_2x2, 'Widget'),
              ].indexed)
                Expanded(
                  child: Semantics(
                    selected: tab == i,
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => selectTab(i),
                      child: AnimatedContainer(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: tab == i
                              ? (dark ? const Color(0x32ffffff) : forest)
                              : const Color(0x00ffffff),
                          borderRadius: BorderRadius.circular(35),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              item.$1,
                              size: 23,
                              color: i == tab ? (dark ? sand : pearl) : ink,
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.$2,
                                style: TextStyle(
                                  color: i == tab ? (dark ? sand : pearl) : ink,
                                  fontWeight: i == tab
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
