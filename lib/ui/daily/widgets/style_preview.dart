import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../domain/models/appearance.dart';
import '../../../domain/models/verse.dart';
import '../../core/ui/dawn.dart';

class StylePreview extends StatelessWidget {
  final String directory;
  final Verse v;
  final ReferenceMode referenceMode;
  final String date;
  final Appearance style;
  final bool arabic;
  final double height;
  const StylePreview(
    this.v,
    this.date,
    this.style,
    this.arabic, {
    required this.height,
    required this.referenceMode,
    required this.directory,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final ink = Color(style.color);
    final wide = style.layout == 4;
    final caption = v.captionFor(referenceMode);
    final align = [
      TextAlign.left,
      TextAlign.center,
      TextAlign.right,
    ][style.align];
    Widget reading(bool ar, double size, LockStyle look) => Text(
      ar ? v.shortArabic : v.shortText,
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      textAlign: align,
      style: TextStyle(
        fontStyle: !ar && look == LockStyle.elegant
            ? FontStyle.italic
            : FontStyle.normal,
        fontFamily: ar
            ? Appearance.scripts[style.script]
            : look == LockStyle.elegant
            ? 'Georgia'
            : Appearance.faces[style.face],
        fontSize: size * style.scale,
        height: 1.25,
      ),
    );
    Widget block(bool second) {
      final look = wide
          ? LockStyle.minimal
          : second
          ? style.lock.secondary
          : style.lock.primary;
      final ar =
          v.quran && !wide && (second || arabic || look == LockStyle.arabic);
      final compact = look == LockStyle.compact;
      final framed = look == LockStyle.frosted || look == LockStyle.outline;
      return Container(
        width: wide ? 304 : 158,
        height: wide ? null : 72,
        padding: EdgeInsets.symmetric(horizontal: framed ? 7 : 1, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          color: look == LockStyle.frosted ? ink.withValues(alpha: .20) : null,
          border: look == LockStyle.outline
              ? Border.all(color: ink.withValues(alpha: .65))
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: [
            Alignment.centerLeft,
            Alignment.center,
            Alignment.centerRight,
          ][style.align],
          child: SizedBox(
            width: wide
                ? 302
                : framed
                ? 142
                : 156,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (wide && v.quran) ...[
                  reading(true, 25, look),
                  const SizedBox(height: 7),
                ],
                reading(
                  ar,
                  wide
                      ? 17
                      : ar
                      ? (compact
                            ? 16
                            : look == LockStyle.arabic
                            ? 24
                            : 20)
                      : compact
                      ? 11
                      : 13,
                  look,
                ),
                if (caption.isNotEmpty) ...[
                  SizedBox(height: compact ? 0 : 2),
                  Text(
                    '${look == LockStyle.elegant ? "✦  " : ""}$caption',
                    textAlign: align,
                    style: TextStyle(
                      fontSize: compact ? 10 : 11,
                      fontWeight: FontWeight.w600,
                      color: ink.withValues(alpha: .82),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: style.light ? paper : forest,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Dawn(style, directory, preview: true, wide: wide),
          Center(
            child: DefaultTextStyle(
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
              child: MediaQuery.withNoTextScaling(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: wide
                        ? block(false)
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                style.layout == 2
                                    ? (caption.isEmpty ? v.shortText : caption)
                                    : date,
                              ),
                              const Text(
                                '09:41',
                                style: TextStyle(
                                  fontSize: 67,
                                  fontWeight: FontWeight.w600,
                                  height: 1.07,
                                  letterSpacing: -3,
                                ),
                              ),
                              const SizedBox(height: 8),
                              switch (style.layout) {
                                1 => Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    block(false),
                                    if (v.quran) ...[
                                      const SizedBox(width: 10),
                                      block(true),
                                    ],
                                  ],
                                ),
                                2 => const SizedBox(height: 36),
                                3 => Container(
                                  width: 54,
                                  height: 54,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: ink.withValues(alpha: .16),
                                  ),
                                  child: Text(caption.isEmpty ? "“" : v.id),
                                ),
                                _ => block(false),
                              },
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
