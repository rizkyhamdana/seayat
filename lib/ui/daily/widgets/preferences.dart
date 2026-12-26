import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../domain/models/feed.dart';
import '../../../domain/models/verse.dart';
import '../../../domain/models/collection.dart';
import '../../core/ui/dawn.dart';
import '../view_models/daily_model.dart';
import 'widget_settings.dart';

class ReadingPreferences extends StatefulWidget {
  final DailyModel model;
  final bool first;
  const ReadingPreferences(this.model, {this.first = false, super.key});
  @override
  State<ReadingPreferences> createState() => _PreferencesState();
}

class _PreferencesState extends State<ReadingPreferences> {
  late final initial = widget.model.feed;
  late int sources = initial.sources,
      moods = initial.moods,
      period = initial.period;
  late bool english = initial.english, hide = initial.hide;
  late ReferenceMode appRef = initial.appRef,
      homeRef = initial.homeRef,
      lockRef = initial.lockRef;
  bool saving = false;
  Feed get draft => Feed(
    sources: sources,
    moods: moods,
    period: period,
    english: english,
    hide: hide,
    appRef: appRef,
    homeRef: homeRef,
    lockRef: lockRef,
  );
  Future<void> save() async {
    if (saving || sources == 0) return;
    setState(() => saving = true);
    final ok = await widget.model.configure(draft);
    if (!mounted) return;
    if (ok && !widget.first) {
      Navigator.pop(context);
      return;
    }
    setState(() => saving = false);
    if (!ok && mounted) notice(context, 'Pilihan belum tersimpan. Coba lagi.');
  }

  Widget referenceOptions(
    String name,
    ReferenceMode mode,
    ValueChanged<ReferenceMode> change,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 7),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final choice in ReferenceMode.values)
              option(
                choice.label,
                mode == choice,
                () => setState(() => change(choice)),
              ),
          ],
        ),
      ],
    ),
  );
  Widget title(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
    child: Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 19,
        letterSpacing: -.4,
      ),
    ),
  );
  Widget option(String name, bool active, VoidCallback tap) => Semantics(
    selected: active,
    child: CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      borderRadius: BorderRadius.circular(24),
      color: active ? forest : CupertinoColors.white,
      onPressed: tap,
      child: Text(
        name,
        style: TextStyle(
          fontSize: 15,
          color: active ? pearl : forest,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final count = sources == 0 ? 0 : draft.arrange(widget.model.catalog).length;
    return CupertinoPageScaffold(
      backgroundColor: paper,
      child: SafeArea(
        child: Column(
          children: [
            if (!widget.first)
              Row(
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Icon(
                      CupertinoIcons.chevron_back,
                      semanticLabel: 'Kembali',
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Preferensi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 56),
                ],
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 26),
                children: [
                  if (widget.first)
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        image: const DecorationImage(
                          image: AssetImage('assets/dawn.png'),
                          fit: BoxFit.cover,
                          alignment: Alignment(0, .45),
                          colorFilter: ColorFilter.mode(
                            Color(0x43041c25),
                            BlendMode.darken,
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(22, 26, 22, 27),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seayat',
                            style: TextStyle(
                              fontFamily: 'Georgia',
                              fontStyle: FontStyle.italic,
                              color: pearl,
                              fontSize: 46,
                              letterSpacing: -2,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'A little pause, every day.',
                            style: TextStyle(fontSize: 16, color: pearl),
                          ),
                        ],
                      ),
                    ),
                  if (!widget.first) _WidgetStatusCard(widget.model),
                  title('Apa yang ingin kamu baca?'),
                  const Text(
                    'Pilih satu atau beberapa sumber.',
                    style: TextStyle(color: Color(0xff496365), fontSize: 15),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: CupertinoColors.white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        for (final (i, label) in Feed.labels.indexed) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.only(left: 58),
                              child: SizedBox(
                                height: .6,
                                width: double.infinity,
                                child: ColoredBox(color: Color(0xffdbe6e1)),
                              ),
                            ),
                          Semantics(
                            selected: draft.allows(i),
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              onPressed: () =>
                                  setState(() => sources ^= 1 << i),
                              child: Row(
                                children: [
                                  Icon(
                                    [
                                      CupertinoIcons.book,
                                      CupertinoIcons.book_fill,
                                      CupertinoIcons.chat_bubble,
                                      CupertinoIcons.compass,
                                      CupertinoIcons.sun_max,
                                    ][i],
                                    size: 22,
                                    color: const Color(0xff396960),
                                  ),
                                  const SizedBox(width: 15),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 17,
                                        color: forest,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    draft.allows(i)
                                        ? CupertinoIcons
                                              .check_mark_circled_solid
                                        : CupertinoIcons.circle,
                                    color: draft.allows(i)
                                        ? forest
                                        : const Color(0xffbac9c4),
                                    size: 23,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  title('Bagaimana perasaanmu?'),
                  Wrap(
                    spacing: 7,
                    runSpacing: 8,
                    children: [
                      option(
                        'Otomatis',
                        moods == 0,
                        () => setState(() => moods = 0),
                      ),
                      for (final mood in Mood.values)
                        option(
                          mood.label,
                          moods & (1 << mood.index) != 0,
                          () => setState(() => moods ^= 1 << mood.index),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    moods == 0
                        ? 'Otomatis merotasi semua tema dari sumber pilihanmu.'
                        : 'Bacaan dari salah satu suasana hati yang kamu pilih akan muncul bergantian.',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xff496365),
                      height: 1.4,
                    ),
                  ),
                  title('Ganti bacaan'),
                  Wrap(
                    spacing: 7,
                    runSpacing: 8,
                    children: [
                      for (final h in Feed.hours)
                        option(
                          h == 24 ? 'Harian' : '$h jam',
                          period == h,
                          () => setState(() => period = h),
                        ),
                    ],
                  ),
                  title('Bahasa kutipan'),
                  Wrap(
                    spacing: 7,
                    children: [
                      option(
                        'Indonesia',
                        !english,
                        () => setState(() => english = false),
                      ),
                      option(
                        'English',
                        english,
                        () => setState(() => english = true),
                      ),
                    ],
                  ),
                  title('Rujukan bacaan'),
                  const Text(
                    'Lengkap menampilkan QS. Al-Insyirah 94:6. Ringkas hanya menampilkan QS. 94:6. Sembunyikan menampilkan teks saja.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: Color(0xff496365),
                    ),
                  ),
                  const SizedBox(height: 14),
                  referenceOptions('Aplikasi', appRef, (v) => appRef = v),
                  referenceOptions('Layar Utama', homeRef, (v) => homeRef = v),
                  referenceOptions('Layar Kunci', lockRef, (v) => lockRef = v),
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Tampilkan sumber kutipan umum'),
                      ),
                      CupertinoSwitch(
                        value: !hide,
                        onChanged: (v) => setState(() => hide = !v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Rujukan lengkap tetap ada di detail bacaan. Jika widget tidak mengikuti pilihan ini, atur Rujukan langsung di widget Seayat Hari Ini atau Ayat Arab.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xff496365),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoButton.filled(
                  borderRadius: BorderRadius.circular(26),
                  onPressed: count == 0 || saving ? null : save,
                  child: saving
                      ? const CupertinoActivityIndicator(color: pearl)
                      : Text(
                          count == 0
                              ? 'Pilih sumber bacaan'
                              : '${widget.first ? "Mulai" : "Simpan"} · $count bacaan',
                          textAlign: TextAlign.center,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WidgetStatusCard extends StatefulWidget {
  const _WidgetStatusCard(this.model);
  final DailyModel model;
  @override
  State<_WidgetStatusCard> createState() => _WidgetStatusCardState();
}

class _WidgetStatusCardState extends State<_WidgetStatusCard> {
  late Future<WidgetStatus> check = widget.model.widgetStatus();

  @override
  Widget build(BuildContext context) => FutureBuilder<WidgetStatus>(
    future: check,
    builder: (context, snapshot) {
      final state = snapshot.data;
      final loading = snapshot.connectionState != ConnectionState.done;
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 15),
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Sinkronisasi widget',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: loading
                      ? null
                      : () => setState(() {
                          check = widget.model.widgetStatus();
                        }),
                  child: const Text('Cek lagi', style: TextStyle(fontSize: 14)),
                ),
              ],
            ),
            if (loading)
              const CupertinoActivityIndicator()
            else if (state == null)
              const Text('Status belum bisa diperiksa.')
            else if (!state.linked)
              const Text(
                'Akses bersama belum tersedia. Gunakan pengaturan langsung di widget Seayat Hari Ini pada iOS 17 atau lebih baru.',
              )
            else ...[
              for (final item in [
                ('Layar Utama', state.home),
                ('Layar Kunci', state.lock),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Icon(
                        item.$2
                            ? CupertinoIcons.check_mark_circled_solid
                            : CupertinoIcons.clock,
                        size: 17,
                        color: forest,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${item.$1} · ${item.$2 ? "Sudah dibaca" : "Menunggu widget"}',
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              const Text(
                'Status menunjukkan apakah widget sudah membaca pengaturan terakhir yang disimpan. Untuk mengikuti aplikasi, matikan “Atur bacaan di widget” dan pilih Rujukan → Ikuti preferensi.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: Color(0xff496365),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
