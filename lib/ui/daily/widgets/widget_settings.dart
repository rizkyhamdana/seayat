import '../../../domain/models/verse.dart';
import 'effects.dart';
import "../../../domain/models/appearance.dart";
import "../../core/ui/dawn.dart";
import "style_preview.dart";

import 'package:cupertino_ui/cupertino_ui.dart';

import '../view_models/daily_model.dart';

const heading = TextStyle(
  fontSize: 32,
  fontWeight: FontWeight.w700,
  letterSpacing: -.8,
);
void notice(BuildContext context, String message) {
  showCupertinoDialog<void>(
    context: context,
    builder: (c) => CupertinoAlertDialog(
      content: Text(message),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(c),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}

class WidgetSettings extends StatefulWidget {
  final DailyModel model;
  final Verse? poster;
  const WidgetSettings(this.model, {super.key, this.poster});
  @override
  State<WidgetSettings> createState() => _WidgetSettingsState();
}

class _WidgetSettingsState extends State<WidgetSettings> {
  DailyModel get m => widget.model;
  late Appearance draft = m.style;
  int placement = 1;
  double get position => const [.36, .5, .68][placement];
  bool locked = true;
  int panel = 0;
  void typography({int? face, int? script, int? size, int? align}) =>
      update(draft.copy(face: face, script: script, size: size, align: align));

  bool saved = false;
  static const labels = ['Gunung', 'Terang', 'Malam', 'Laut'];
  void update(Appearance next) {
    if (m.busy) return;
    setState(() {
      draft = next;
      saved = false;
    });
  }

  Future<void> choosePhoto() async {
    final result = await m.pickPhoto();
    if (!mounted || result == null) return;
    if (result.isEmpty) {
      notice(context, 'Foto tidak dapat dibuka. Pilih gambar lain.');
      return;
    }
    update(draft.copy(photo: result, brightness: -25));
  }

  bool naming = false;
  String name = '';
  Future<void> savePreset() async {
    if (m.busy) return;
    final key = name.trim();
    if (key.isEmpty ||
        m.presets.any((p) => p.name.toLowerCase() == key.toLowerCase())) {
      notice(
        context,
        key.isEmpty
            ? 'Isi nama preset.'
            : 'Nama sudah dipakai. Pilih nama lain.',
      );
      return;
    }
    final ok = await m.changePreset(
      key,
      replacement: Preset(key, draft, m.arabic),
    );
    if (!mounted) return;
    if (!ok) {
      notice(context, 'Preset gagal disimpan.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      name = '';
      naming = false;
    });
  }

  Future<void> removePreset(Preset p) async {
    final yes = await showCupertinoDialog<bool>(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: Text('Hapus “${p.name}”?'),
        content: const Text('Tampilan yang sedang dipakai tetap sama.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final ok = await m.changePreset(p.name);
    if (!ok && mounted) notice(context, 'Preset gagal dihapus.');
  }

  List<Widget> presets() => [
    label('Preset saya'),
    if (naming)
      Row(
        children: [
          Expanded(
            child: CupertinoTextField(
              autofocus: true,
              maxLength: 32,
              placeholder: 'Nama preset',
              onChanged: (v) => name = v,
              onSubmitted: (_) => savePreset(),
            ),
          ),
          CupertinoButton(
            onPressed: m.busy ? null : savePreset,
            child: const Text('Buat'),
          ),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => setState(() {
              name = '';
              naming = false;
            }),
            child: const Icon(
              CupertinoIcons.xmark_circle,
              semanticLabel: 'Batal',
            ),
          ),
        ],
      )
    else
      CupertinoButton.filled(
        onPressed: m.busy ? null : () => setState(() => naming = true),
        child: const Text('Simpan sebagai preset'),
      ),
    note(
      'Pilih preset untuk mencobanya. Ketuk Simpan untuk memakai tampilan ini.',
    ),
    for (final p in m.presets)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Container(
          decoration: BoxDecoration(
            color: CupertinoColors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Expanded(
                child: CupertinoButton(
                  padding: const EdgeInsets.all(10),
                  onPressed: m.busy
                      ? null
                      : () => update(
                          p.style.copy(lock: draft.lock, layout: draft.layout),
                        ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 60,
                          height: 72,
                          child: Dawn(p.style, m.directory, preview: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${p.style.photo.isEmpty ? labels[p.style.scene] : "Galeri"} · Lebar',
                              style: const TextStyle(
                                color: CupertinoColors.systemGrey,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              CupertinoButton(
                onPressed: m.busy ? null : () => removePreset(p),
                child: Icon(
                  CupertinoIcons.trash,
                  size: 19,
                  semanticLabel: 'Hapus preset ${p.name}',
                ),
              ),
            ],
          ),
        ),
      ),
  ];
  Future<void> apply() async {
    final ok = await m.apply(draft, m.arabic);
    if (!mounted) return;
    if (ok) {
      setState(() => saved = true);
    } else {
      notice(context, 'Belum tersimpan. Coba lagi.');
    }
  }

  Future<void> export(bool plain) async {
    final ok = await m.export(
      draft,
      plain,
      verse: widget.poster,
      position: position,
    );
    if (!ok && mounted) {
      notice(context, 'Wallpaper belum bisa dibuat. Coba lagi.');
    }
  }

  Widget label(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 9),
    child: Text(
      text,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
    ),
  );
  Widget note(String text) => Padding(
    padding: const EdgeInsets.only(top: 9),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        color: Color(0xff52646a),
        height: 1.38,
      ),
    ),
  );
  Widget segment(
    List<String> names,
    int selected,
    ValueChanged<int> onChange,
  ) => CupertinoSlidingSegmentedControl<int>(
    groupValue: selected,
    children: {
      for (final (i, name) in names.indexed)
        i: Text(
          name,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
    },
    onValueChanged: (i) {
      if (i != null) onChange(i);
    },
  );
  Widget tile(
    bool selected,
    String title,
    Widget content,
    VoidCallback onTap,
  ) => Expanded(
    child: Semantics(
      selected: selected,
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        onPressed: onTap,
        child: Column(
          children: [
            Container(
              height: panel == 0 ? 72 : 56,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: CupertinoColors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? forest : const Color(0x15000000),
                  width: selected ? 2.5 : .5,
                ),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  content,
                  if (selected)
                    const Positioned(
                      right: 4,
                      bottom: 4,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: forest,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.check_mark_circled_solid,
                          color: CupertinoColors.white,
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: forest,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    ),
  );
  List<Widget> backgrounds() => [
    label('Latar'),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, name) in labels.indexed)
          tile(
            draft.photo.isEmpty && draft.scene == i,
            name,
            Image.asset(
              'assets/${Appearance.scenes[i]}.png',
              fit: BoxFit.cover,
              alignment: Alignment.bottomCenter,
            ),
            () => update(
              draft.copy(
                scene: i,
                brightness: draft.photo.isEmpty ? draft.brightness : 0,
              ),
            ),
          ),
        tile(
          draft.photo.isNotEmpty,
          'Galeri',
          draft.photo.isEmpty
              ? const Icon(CupertinoIcons.photo_on_rectangle, size: 24)
              : Dawn(draft, m.directory),
          choosePhoto,
        ),
      ],
    ),
    const SizedBox(height: 12),
    Effects(draft, update),
    if (widget.poster == null) ...[
      if (draft.photo.isNotEmpty)
        Row(
          children: [
            const Flexible(
              child: Text(
                'Posisi foto di widget',
                style: TextStyle(fontSize: 14),
              ),
            ),
            Expanded(
              child: CupertinoSlider(
                value: draft.focus.toDouble(),
                min: 0,
                max: 100,
                onChanged: (v) => update(draft.copy(focus: v.round())),
              ),
            ),
          ],
        ),
      note(
        'Tampilan ini juga dipakai di halaman Hari ini. Warna widget Layar Kunci mengikuti iOS.',
      ),
    ],
    label('Ekspor wallpaper'),
    Container(
      decoration: BoxDecoration(
        color: CupertinoColors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          for (final plain in [false, true])
            CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
              onPressed: m.busy ? null : () => export(plain),
              child: Row(
                children: [
                  Icon(
                    plain ? CupertinoIcons.photo : CupertinoIcons.textformat,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      plain ? 'Hanya latar' : 'Bacaan selebar layar',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const Icon(CupertinoIcons.share, size: 18),
                ],
              ),
            ),
        ],
      ),
    ),
    note(
      'Simpan gambar ke Foto untuk memakainya sebagai wallpaper. Teks pada gambar tidak berganti otomatis.',
    ),
  ];
  List<Widget> fonts() => [
    label('Terjemahan'),
    Row(
      children: [
        for (final (i, name) in [
          'Georgia',
          'Sistem',
          'Palatino',
          'Avenir',
        ].indexed)
          tile(
            draft.face == i,
            name,
            Center(
              child: Text(
                'Aa',
                style: TextStyle(fontSize: 27, fontFamily: Appearance.faces[i]),
              ),
            ),
            () => typography(face: i),
          ),
      ],
    ),
    label('Teks Arab'),
    Row(
      children: [
        for (final (i, name) in ['Geeza', 'Damascus', 'Al Nile'].indexed)
          tile(
            draft.script == i,
            name,
            Center(
              child: Text(
                'سلام',
                style: TextStyle(
                  fontSize: 24,
                  fontFamily: Appearance.scripts[i],
                ),
              ),
            ),
            () => typography(script: i),
          ),
      ],
    ),
    label('Ukuran huruf'),
    segment(
      ['Kecil', 'Sedang', 'Besar'],
      draft.size,
      (i) => typography(size: i),
    ),
    label('Perataan teks'),
    segment(
      ['Kiri', 'Tengah', 'Kanan'],
      draft.align,
      (i) => typography(align: i),
    ),
    if (widget.poster == null)
      note('iOS menyesuaikan ukuran huruf agar teks muat di widget.'),
  ];
  Widget guideStep(int number, String title, String body) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: sage, shape: BoxShape.circle),
          child: Text(
            '$number',
            style: const TextStyle(
              fontSize: 15,
              color: forest,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: forest,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: Color(0xff52646a),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget lockGuide(double height) => ListView(
    key: const ValueKey('lock-guide'),
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 32),
    children: [
      StylePreview(
        m.today,
        m.date,
        const Appearance(scene: 2, ink: 1, layout: 1, face: 1),
        false,
        directory: m.directory,
        referenceMode: m.feed.lockRef,
        height: height.clamp(192, 220),
      ),
      const SizedBox(height: 10),
      const Text(
        'Pratinjau gaya Minimal',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: Color(0xff52646a)),
      ),
      const SizedBox(height: 22),
      const Text(
        'Cara mengatur widget',
        style: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: forest,
          letterSpacing: -.4,
        ),
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: CupertinoColors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            guideStep(
              1,
              'Buka Layar Kunci',
              'Tekan lama layar terkunci, pilih Sesuaikan, lalu pilih Layar Kunci.',
            ),
            guideStep(
              2,
              'Tambahkan Seayat',
              'Pilih Seayat Hari Ini untuk bacaan pilihanmu atau Ayat Arab khusus Al-Qur’an.',
            ),
            guideStep(
              3,
              'Ketuk widget yang terpasang',
              'Pilih Rujukan untuk mengatur label widget ini. Aktifkan “Atur bacaan di widget” untuk mengganti sumber dan suasana hati.',
            ),
            guideStep(4, 'Simpan di iPhone', 'Tutup panel dan ketuk Selesai.'),
          ],
        ),
      ),
      note(
        'Pengaturan langsung tersedia untuk widget persegi panjang di iOS 17 atau lebih baru. Jika menu belum muncul setelah pembaruan, hapus widget lama lalu tambahkan kembali.',
      ),
    ],
  );

  Widget posterEditor(BuildContext context, Verse verse) {
    final screen = MediaQuery.sizeOf(context);
    final height = 400.0 * screen.longestSide / screen.shortestSide;
    final align = [
      TextAlign.left,
      TextAlign.center,
      TextAlign.right,
    ][draft.align];
    final ink = Color(draft.color);
    return LayoutBuilder(
      builder: (context, c) => Column(
        children: [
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
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Buat wallpaper',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              CupertinoButton(
                onPressed: m.busy ? null : () => export(false),
                child: const Icon(
                  CupertinoIcons.share,
                  semanticLabel: 'Bagikan wallpaper',
                ),
              ),
            ],
          ),
          if (c.maxHeight > 350)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(draft.color).withValues(alpha: .15),
                    const Color(0xffd7e2df),
                  ],
                ),
              ),
              height: c.maxHeight * .39,
              child: FittedBox(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(42),
                  child: SizedBox(
                    width: 400,
                    height: height,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Dawn(draft, m.directory),
                        Positioned(
                          left: 24,
                          right: 24,
                          top: height * (position - .15),
                          height: height * .30,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: 352,
                              child: MediaQuery.withNoTextScaling(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      verse.shortArabic,
                                      textDirection: TextDirection.rtl,
                                      textAlign: align,
                                      style: TextStyle(
                                        fontFamily:
                                            Appearance.scripts[draft.script],
                                        fontSize: 32 * draft.scale,
                                        color: ink,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      verse.shortText,
                                      textAlign: align,
                                      style: TextStyle(
                                        fontFamily:
                                            Appearance.faces[draft.face],
                                        fontSize: 24 * draft.scale,
                                        color: ink,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      verse.caption,
                                      textAlign: align,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: ink,
                                        fontWeight: FontWeight.w600,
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
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
            child: SizedBox(
              width: double.infinity,
              child: segment(
                ['Tema', 'Huruf'],
                panel,
                (i) => setState(() => panel = i),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              key: ValueKey(panel),
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
              children: [
                label('Posisi teks'),
                segment(
                  ['Atas', 'Tengah', 'Bawah'],
                  placement,
                  (i) => setState(() => placement = i),
                ),
                if (panel == 0) ...backgrounds() else ...fonts(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.poster != null
      ? posterEditor(context, widget.poster!)
      : LayoutBuilder(
          builder: (context, c) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 16, 10),
                child: Row(
                  children: [
                    const Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('Personalisasi', style: heading),
                      ),
                    ),
                    if (!locked)
                      CupertinoButton(
                        color: saved ? sage : forest,
                        borderRadius: BorderRadius.circular(24),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 10,
                        ),
                        onPressed: m.busy ? null : apply,
                        child: Text(
                          saved ? 'Tersimpan ✓' : 'Simpan',
                          style: TextStyle(
                            fontSize: 15,
                            color: saved ? forest : pearl,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: segment(
                    ['Layar Kunci', 'Layar Utama'],
                    locked ? 0 : 1,
                    (i) => setState(() {
                      locked = i == 0;
                      naming = false;
                      name = '';
                      panel = 0;
                    }),
                  ),
                ),
              ),
              if (locked)
                Expanded(child: lockGuide(c.maxHeight * .31))
              else ...[
                if (c.maxHeight > 350 &&
                    !(naming &&
                        panel == 2 &&
                        MediaQuery.viewInsetsOf(context).bottom > 0))
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: StylePreview(
                      m.today,
                      m.date,
                      draft.copy(layout: 4),
                      false,
                      directory: m.directory,
                      referenceMode: m.feed.homeRef,
                      height: ((c.maxWidth - 36) * 394 / 840).clamp(
                        112,
                        c.maxHeight * .32,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                  child: SizedBox(
                    width: double.infinity,
                    child: segment(
                      ['Tema', 'Huruf', 'Preset'],
                      panel,
                      (i) => setState(() {
                        if (panel != i) {
                          name = '';
                          naming = false;
                        }
                        panel = i;
                      }),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    key: ValueKey(panel),
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    children: [
                      if (!m.linked && panel == 0)
                        note(
                          'Di instalasi ini, tema hanya berlaku dalam aplikasi. Widget memakai gaya bawaan.',
                        ),
                      ...[backgrounds, fonts, presets][panel](),
                      if (panel == 0)
                        note(
                          'Untuk mengatur rujukan langsung di iOS, tekan lama widget Seayat Hari Ini ukuran sedang, lalu pilih Edit Widget → Rujukan.',
                        ),
                      CupertinoButton(
                        onPressed: () => update(
                          Appearance(lock: draft.lock, layout: draft.layout),
                        ),
                        child: const Text(
                          'Kembalikan gaya awal',
                          style: TextStyle(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
}
