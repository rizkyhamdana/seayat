import 'dart:io';

import '../../../domain/models/appearance.dart';

import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';

const forest = Color(0xff103f46),
    paper = Color(0xfff3f5f2),
    sage = Color(0xffdaebe9);
const pearl = Color(0xfffffaf2), sand = Color(0xffffcca6);

class Dawn extends StatelessWidget {
  final Appearance style;
  final String directory;
  final bool wide, preview;
  const Dawn(
    this.style,
    this.directory, {
    this.wide = false,
    this.preview = false,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final radius = style.blur * (preview ? 0.7 : 1.0);
    final amount = style.brightness;
    final image = style.photo.isEmpty
        ? Image.asset(
            style.image,
            fit: preview && wide ? BoxFit.fill : BoxFit.cover,
            alignment: const Alignment(0, .25),
          )
        : Image.file(
            File('$directory/${style.photo}'),
            alignment: preview
                ? Alignment(0, style.focus / 50 - 1)
                : Alignment.center,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                Image.asset(style.image, fit: BoxFit.cover),
          );
    return RepaintBoundary(
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImageFiltered(
              enabled: radius > 0,
              imageFilter: ui.ImageFilter.blur(
                sigmaX: radius,
                sigmaY: radius,
                tileMode: ui.TileMode.clamp,
              ),
              child: image,
            ),
            if (amount != 0)
              ColoredBox(
                color:
                    (amount < 0 ? CupertinoColors.black : CupertinoColors.white)
                        .withValues(alpha: amount.abs() / 100),
              ),
            if (preview)
              ColoredBox(
                color:
                    (style.light
                            ? CupertinoColors.white
                            : CupertinoColors.black)
                        .withValues(alpha: wide ? 0.30 : 0.15),
              ),
          ],
        ),
      ),
    );
  }
}

class Glass extends StatelessWidget {
  const Glass({required this.child, this.dark = true, super.key});
  final Widget child;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(48);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const [Color(0x8a0e303a), Color(0x77071c26)]
                  : const [Color(0xf7ffffff), Color(0xe5ffffff)],
            ),
            borderRadius: radius,
            border: Border.all(
              color: dark ? const Color(0x50ffffff) : CupertinoColors.white,
              width: .7,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
