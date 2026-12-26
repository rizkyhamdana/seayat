class PassageLine {
  final String id, arabic, text;
  final String? notes;
  const PassageLine(this.id, this.arabic, this.text, this.notes);
}

enum ReferenceMode {
  full('Lengkap'),
  compact('Ringkas'),
  hidden('Sembunyikan');

  const ReferenceMode(this.label);
  final String label;
  static ReferenceMode read(Object? raw) =>
      values.firstWhere((v) => v.name == raw, orElse: () => full);
}

class Verse {
  final ReferenceMode mode;
  final String id, name, arabic, text, contextNote, prompt;
  final String? notes;
  final String shortText, shortArabic;
  final bool excerpt;
  final int sourceCode;
  final List<int> moods;
  final String? en;
  final bool hidden, english;
  bool get quran => sourceCode == 0;
  bool get bible => sourceCode == 1;
  String get credit => quran
      ? 'Al-Qur’an'
      : bible
      ? 'Alkitab'
      : 'Seayat';
  Verse localize(bool useEnglish, bool hide, ReferenceMode selected) {
    final translated = useEnglish && en != null;
    if (!translated && !hide && !english && !hidden && selected == mode) {
      return this;
    }
    return Verse(
      id,
      name,
      arabic,
      !quran && translated ? en! : text,
      notes,
      contextNote,
      prompt,
      passage,
      translated ? en! : shortText,
      shortArabic,
      excerpt,
      sourceCode,
      moods,
      en,
      hide && sourceCode >= 2,
      translated,
      selected,
    );
  }

  String get caption => captionFor(mode);
  String captionFor(ReferenceMode selected) {
    if (hidden || selected == ReferenceMode.hidden) return '';
    final label = selected == ReferenceMode.full
        ? reference
        : quran
        ? 'QS. $id'
        : name;
    return excerpt ? 'Penggalan · $label' : label;
  }

  final List<PassageLine> passage;
  const Verse(
    this.id,
    this.name,
    this.arabic,
    this.text,
    this.notes,
    this.contextNote,
    this.prompt,
    this.passage,
    this.shortText,
    this.shortArabic,
    this.excerpt,
    this.sourceCode,
    this.moods,
    this.en,
    this.hidden,
    this.english, [
    this.mode = ReferenceMode.full,
  ]);
  String get reference => quran
      ? 'QS. $name $id'
      : bible
      ? 'Alkitab · $name'
      : '$name · Seayat';
  factory Verse.fromJson(Map<String, dynamic> j, Map<String, dynamic> study) =>
      Verse(
        j['id'],
        j['name'],
        j['arabic'],
        j['text'],
        j['notes'],
        study['context'],
        study['prompt'],
        List<PassageLine>.unmodifiable(
          (study['passage'] as List).map(
            (e) => PassageLine(e['id'], e['arabic'], e['text'], e['notes']),
          ),
        ),
        j['quote'] ?? j['display'] ?? j['text'],
        j['phrase'] ?? j['arabic'],
        j['quote'] != null,
        j['sourceCode'] ?? 0,
        List<int>.from(j['moods'] ?? []),
        j['en'],
        false,
        false,
      );
}

// Count civil days, independent of daylight-saving changes.
int dayIndex(DateTime local, int count) {
  final day = DateTime.utc(
    local.year,
    local.month,
    local.day - (local.hour < 5 ? 1 : 0),
  );
  return day.difference(DateTime.utc(2026, 4, 6)).inDays % count;
}
