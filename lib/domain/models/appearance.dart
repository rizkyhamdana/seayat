enum LockStyle { minimal, frosted, outline, elegant, arabic, compact }

class LockLook {
  final LockStyle primary, secondary;
  final int face, script, size, align;
  const LockLook({
    this.primary = LockStyle.minimal,
    this.secondary = LockStyle.minimal,
    this.face = 1,
    this.script = 0,
    this.size = 1,
    this.align = 1,
  });
  LockLook copy({
    LockStyle? primary,
    LockStyle? secondary,
    int? face,
    int? script,
    int? size,
    int? align,
  }) => LockLook(
    primary: primary ?? this.primary,
    secondary: secondary ?? this.secondary,
    face: face ?? this.face,
    script: script ?? this.script,
    size: size ?? this.size,
    align: align ?? this.align,
  );
  Map<String, Object> get values => {
    'primary': primary.name,
    'secondary': secondary.name,
    'face': face,
    'script': script,
    'size': size,
    'align': align,
  };
  factory LockLook.read(Map raw) {
    final data = raw['lock'];
    if (data is! Map) {
      return LockLook(
        face: _index(raw, 'face', 4, 1),
        script: _index(raw, 'script', 3),
        size: _index(raw, 'size', 3, 1),
        align: _index(raw, 'align', 3, 1),
      );
    }
    LockStyle style(String key, LockStyle fallback) => LockStyle.values
        .firstWhere((v) => v.name == data[key], orElse: () => fallback);
    return LockLook(
      primary: style('primary', LockStyle.minimal),
      secondary: style('secondary', LockStyle.minimal),
      face: _index(data, 'face', 4, 1),
      script: _index(data, 'script', 3),
      size: _index(data, 'size', 3, 1),
      align: _index(data, 'align', 3, 1),
    );
  }
}

int _index(Map raw, String key, int max, [int fallback = 0]) {
  final i = raw[key];
  return i is int && i >= 0 && i < max ? i : fallback;
}

class Appearance {
  final LockLook lock;
  final String photo;
  final int focus, blur, brightness, ink;
  final int scene, face, size, layout, align, script;
  const Appearance({
    this.scene = 0,
    this.photo = '',
    this.focus = 50,
    this.blur = 0,
    this.brightness = 0,
    this.ink = 0,
    this.face = 0,
    this.size = 1,
    this.lock = const LockLook(),
    this.layout = 1,
    this.align = 1,
    this.script = 0,
  });
  static const scenes = ['dawn', 'light', 'night', 'ocean'];
  static const faces = ['Georgia', null, 'Palatino', 'Avenir Next'];
  static const scripts = ['Geeza Pro', 'Damascus', 'Al Nile'];
  bool get light =>
      ink == 0 ? scene == 1 && photo.isEmpty : ink == 5 || ink == 6;
  static const colors = [
    0xfffffaf2,
    0xffffffff,
    0xffffdfa4,
    0xffacffe1,
    0xffffc9d9,
    0xff103f46,
    0xff121729,
    0xffc5caff,
  ];
  int get color => colors[ink == 0 && light ? 5 : ink];
  String get image => 'assets/${scenes[scene]}.png';
  double get scale => [.88, 1.0, 1.12][size];
  Appearance copy({
    int? scene,
    String? photo,
    int? focus,
    int? blur,
    int? brightness,
    int? ink,
    int? face,
    int? size,
    LockLook? lock,
    int? layout,
    int? align,
    int? script,
  }) => Appearance(
    scene: scene ?? this.scene,
    photo: photo ?? (scene == null ? this.photo : ''),
    focus: focus ?? this.focus,
    blur: blur ?? this.blur,
    brightness: brightness ?? this.brightness,
    ink: ink ?? this.ink,
    face: face ?? this.face,
    size: size ?? this.size,
    lock: lock ?? this.lock,
    layout: layout ?? this.layout,
    align: align ?? this.align,
    script: script ?? this.script,
  );
  Map<String, Object> get values => {
    'photo': photo,
    'focus': focus,
    'blur': blur,
    'brightness': brightness,
    'ink': ink,
    'scene': scene,
    'face': face,
    'size': size,
    'lock': lock.values,
    'layout': layout,
    'align': align,
    'script': script,
  };
  factory Appearance.read(Object? raw) {
    if (raw is! Map) return const Appearance();
    return Appearance(
      scene: _index(raw, 'scene', 4),
      photo:
          raw['photo'] is String &&
              RegExp(r'^[a-fA-F0-9-]{36}\.jpg$').hasMatch(raw['photo'])
          ? raw['photo']
          : '',
      focus: _index(raw, 'focus', 101, 50),
      blur: _index(raw, 'blur', 25),
      brightness: raw['brightness'] is int
          ? (raw['brightness'] as int).clamp(-80, 80)
          : 0,
      ink: _index(raw, 'ink', colors.length),
      face: _index(raw, 'face', 4),
      size: _index(raw, 'size', 3, 1),
      lock: LockLook.read(raw),
      layout: _index(raw, 'layout', 5, 1),
      align: _index(raw, 'align', 3, 1),
      script: _index(raw, 'script', 3),
    );
  }
}

class Preset {
  final String name;
  final Appearance style;
  final bool arabic;
  const Preset(this.name, this.style, this.arabic);
  Map<String, Object> get values => {
    ...style.values,
    'name': name,
    'arabic': arabic,
  };
}
