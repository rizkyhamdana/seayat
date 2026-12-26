import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../domain/models/collection.dart';
import '../../../domain/models/verse.dart';
import '../../core/ui/dawn.dart';
import 'widget_settings.dart';

class Discover extends StatefulWidget {
  final List<Verse> verses;
  final ValueChanged<Verse> open;
  const Discover(this.verses, this.open, {super.key});
  @override
  State<Discover> createState() => _DiscoverState();
}

class _DiscoverState extends State<Discover> {
  late final index = VerseIndex(widget.verses);
  Mood? mood;
  final search = TextEditingController();
  final results = ScrollController();
  @override
  void dispose() {
    results.dispose();
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = search.text.trim();
    final result = index.find(mood, query);
    return ColoredBox(
      color: paper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (MediaQuery.sizeOf(context).height > 490) ...[
                  const Text('Jelajahi', style: heading),
                  const SizedBox(height: 14),
                ],
                CupertinoSearchTextField(
                  placeholder: 'Cari bacaan atau kata',
                  controller: search,
                  onChanged: (_) {
                    if (results.hasClients) results.jumpTo(0);
                    setState(() {});
                  },
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: results,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
              itemCount: 1 + result.length,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (query.isEmpty) ...[
                        SceneBanner(
                          mood?.scene ?? 'dawn',
                          'SUASANA HATI',
                          mood?.title ?? 'Apa yang kamu rasakan?',
                        ),
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, c) {
                            final cols =
                                MediaQuery.textScalerOf(context).scale(15) >
                                        18 ||
                                    c.maxWidth < 310
                                ? 2
                                : 3;
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final choice in <Mood?>[
                                  null,
                                  ...Mood.values,
                                ])
                                  SizedBox(
                                    width: (c.maxWidth - 8 * (cols - 1)) / cols,
                                    child: Semantics(
                                      selected: mood == choice,
                                      child: CupertinoButton(
                                        color: mood == choice
                                            ? forest
                                            : CupertinoColors.white,
                                        borderRadius: BorderRadius.circular(15),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                          vertical: 12,
                                        ),
                                        onPressed: () {
                                          FocusScope.of(context).unfocus();
                                          setState(() => mood = choice);
                                        },
                                        child: Text(
                                          choice?.label ?? 'Semua',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: mood == choice
                                                ? pearl
                                                : forest,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ] else if (mood != null)
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft,
                          onPressed: () => setState(() => mood = null),
                          child: Text('Dalam ${mood!.label}   ×'),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 16, 2, 12),
                        child: Text(
                          result.isEmpty
                              ? 'Bacaan tidak ditemukan'
                              : '${result.length} ${widget.verses.every((v) => v.quran) ? 'ayat' : 'bacaan'}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Color(0xff466261),
                          ),
                        ),
                      ),
                      if (result.isEmpty) ...[
                        const Text(
                          'Coba kata lain atau nomor ayat seperti 94:6.',
                          style: TextStyle(height: 1.45),
                        ),
                        CupertinoButton(
                          alignment: Alignment.centerLeft,
                          padding: EdgeInsets.zero,
                          onPressed: () {
                            FocusScope.of(context).unfocus();
                            setState(() {
                              search.clear();
                              mood = null;
                            });
                          },
                          child: const Text('Lihat semua bacaan'),
                        ),
                      ],
                    ],
                  );
                }
                return VerseRow(result[i - 1], widget.open);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SceneBanner extends StatelessWidget {
  final String scene, caption, title;
  const SceneBanner(this.scene, this.caption, this.title, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      image: DecorationImage(
        image: AssetImage('assets/$scene.png'),
        alignment: const Alignment(0, .56),
        fit: BoxFit.cover,
      ),
    ),
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0x13051a23), Color(0xdd051a23)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 38, 18, 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            caption,
            style: const TextStyle(
              color: pearl,
              fontSize: 11,
              letterSpacing: 1.8,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Georgia',
              fontSize: 24,
              color: pearl,
              height: 1.2,
            ),
          ),
        ],
      ),
    ),
  );
}

class VerseRow extends StatelessWidget {
  final Verse verse;
  final ValueChanged<Verse> open;
  final bool showArabic;
  const VerseRow(this.verse, this.open, {super.key, this.showArabic = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: CupertinoButton(
      color: CupertinoColors.white,
      borderRadius: BorderRadius.circular(19),
      padding: const EdgeInsets.fromLTRB(18, 15, 16, 17),
      onPressed: () {
        FocusScope.of(context).unfocus();
        open(verse);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (showArabic && verse.quran) ...[
                const Icon(
                  CupertinoIcons.bookmark_fill,
                  color: forest,
                  size: 16,
                ),
                const SizedBox(width: 7),
              ],
              Expanded(
                child: Text(
                  verse.caption.isEmpty ? 'Kutipan' : verse.caption,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xff32675f),
                  ),
                ),
              ),
              const Icon(
                CupertinoIcons.chevron_forward,
                color: Color(0xff69807c),
                size: 14,
              ),
            ],
          ),
          if (showArabic && verse.quran) ...[
            const SizedBox(height: 12),
            Text(
              verse.shortArabic,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: forest,
                fontFamily: 'Geeza Pro',
                fontSize: 26,
                height: 1.55,
              ),
            ),
          ],
          const SizedBox(height: 9),
          Text(
            verse.shortText,
            style: const TextStyle(
              color: forest,
              fontFamily: 'Georgia',
              fontSize: 19,
              height: 1.35,
            ),
          ),
        ],
      ),
    ),
  );
}

class ReadingNote extends StatelessWidget {
  final Verse verse;
  const ReadingNote(this.verse, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 16),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      color: pearl,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (verse.quran) ...[
          if (verse.english) ...[
            Text(
              verse.shortText,
              style: const TextStyle(
                fontFamily: 'Georgia',
                fontSize: 19,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
          ],
          const Text(
            'Konteks ayat',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: forest,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            verse.contextNote,
            style: const TextStyle(height: 1.4, color: forest),
          ),
          const SizedBox(height: 10),
          const Text(
            'Catatan Seayat · Tafsir Kemenag',
            style: TextStyle(fontSize: 13, color: Color(0xff536869)),
          ),
          CupertinoButton(
            padding: const EdgeInsets.only(top: 4),
            alignment: Alignment.centerLeft,
            onPressed: () => Navigator.of(context).push(
              CupertinoPageRoute<void>(builder: (_) => PassageScreen(verse)),
            ),
            child: const Text(
              'Baca rangkaian ayat  ›',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ] else ...[
          Text(
            verse.bible
                ? 'Alkitab · Bible in Basic English'
                : 'Tulisan asli Seayat',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
          ),
          const SizedBox(height: 10),
          Text(
            verse.bible && !verse.english
                ? 'Terjemahan Seayat dari BBE.'
                : '${verse.name} · Seayat',
            style: const TextStyle(color: Color(0xff536869)),
          ),
          if (verse.bible && !verse.english)
            Text(verse.en!, style: const TextStyle(height: 1.4)),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: SizedBox(
            height: 1,
            child: ColoredBox(color: Color(0xffdeddd2)),
          ),
        ),
        const Text(
          'RENUNGAN',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.6,
            color: Color(0xff83542f),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          verse.quran
              ? verse.prompt
              : const [
                  'Siapa yang bisa menemanimu melewati hari ini?',
                  'Hal apa yang bisa kamu lepaskan sejenak?',
                  'Apa satu hal yang ingin kamu pahami lebih dulu?',
                  'Langkah kecil apa yang bisa kamu coba hari ini?',
                  'Apa yang ingin kamu syukuri saat ini?',
                  'Apa yang bisa menunggu sampai besok?',
                  'Apa yang paling kamu butuhkan untuk pulih?',
                  'Dengan siapa kamu ingin berbagi kegembiraan ini?',
                ][verse.moods.first],
          style: const TextStyle(
            fontFamily: 'Georgia',
            height: 1.4,
            fontSize: 20,
            color: forest,
          ),
        ),
      ],
    ),
  );
}

class PassageScreen extends StatelessWidget {
  final Verse verse;
  const PassageScreen(this.verse, {super.key});
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    navigationBar: CupertinoNavigationBar(
      middle: Text(verse.name),
      previousPageTitle: 'Kembali',
    ),
    child: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final line in verse.passage)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                color: line.id == verse.id ? sage : CupertinoColors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    line.id == verse.id
                        ? 'Ayat pilihan · ${line.id}'
                        : 'QS. ${line.id}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    line.arabic,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontSize: 27,
                      height: 1.6,
                      fontFamily: 'Geeza Pro',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    line.text,
                    style: const TextStyle(
                      fontFamily: "Georgia",
                      fontSize: 18,
                      height: 1.45,
                    ),
                  ),
                  if (line.notes != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        line.notes!,
                        style: const TextStyle(fontSize: 14, height: 1.4),
                      ),
                    ),
                ],
              ),
            ),
          const Text(
            'Teks Arab dari Tanzil Project · Terjemahan Kemenag RI melalui QuranEnc',
            style: TextStyle(fontSize: 13, color: Color(0xff536869)),
          ),
        ],
      ),
    ),
  );
}
