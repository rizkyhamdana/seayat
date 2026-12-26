import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../domain/models/appearance.dart';
import '../../core/ui/dawn.dart';

class Effects extends StatelessWidget {
  final Appearance value;
  final ValueChanged<Appearance> onChanged;
  const Effects(this.value, this.onChanged, {super.key});
  static const names = [
    'Otomatis',
    'Putih',
    'Emas',
    'Mint',
    'Merah muda',
    'Hijau tua',
    'Biru tua',
    'Lavender',
  ];
  Widget slider(
    String name,
    IconData icon,
    int current,
    int min,
    int max,
    ValueChanged<int> set,
  ) => Row(
    children: [
      Icon(icon, size: 18),
      const SizedBox(width: 7),
      SizedBox(
        width: 84,
        child: Text(name, style: const TextStyle(fontSize: 14)),
      ),
      Expanded(
        child: CupertinoSlider(
          value: current.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          onChanged: (v) => set(v.round()),
        ),
      ),
      SizedBox(
        width: 44,
        child: Text(
          '$current',
          textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
    decoration: BoxDecoration(
      color: CupertinoColors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        slider(
          'Blur',
          CupertinoIcons.drop,
          value.blur,
          0,
          24,
          (i) => onChanged(value.copy(blur: i)),
        ),
        slider(
          'Kecerahan',
          CupertinoIcons.sun_max,
          value.brightness,
          -80,
          80,
          (i) => onChanged(value.copy(brightness: i)),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 10,
          runSpacing: 5,
          children: [
            const Text(
              'Warna teks',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),

            Text(
              names[value.ink],
              style: const TextStyle(fontSize: 13, color: Color(0xff52646a)),
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, c) => Wrap(
            children: [
              for (final (i, name) in names.indexed)
                SizedBox(
                  width: c.maxWidth / (c.maxWidth >= 352 ? 8 : 4),
                  child: Semantics(
                    label: name,
                    selected: i == value.ink,
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => onChanged(value.copy(ink: i)),
                      child: Container(
                        width: 32,
                        height: 32,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: i == value.ink
                                ? forest
                                : const Color(0x18000000),
                            width: i == value.ink ? 2 : 1,
                          ),
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(Appearance.colors[i]),
                            border: Border.all(color: const Color(0x14000000)),
                          ),
                          child: i == 0
                              ? const Icon(
                                  CupertinoIcons.circle_lefthalf_fill,
                                  size: 16,
                                )
                              : i == value.ink
                              ? Icon(
                                  CupertinoIcons.check_mark,
                                  size: 15,
                                  color: value.light ? pearl : forest,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
