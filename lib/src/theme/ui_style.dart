import 'package:flutter/material.dart';

import '../studio_brand.dart';

/// How the app looks and moves, on this phone. A theme preset sets every
/// part at once; each part can then be changed on its own (Appearance → Theme).
///
/// The app reads the current style through [UiStyle.current], so icons,
/// corners, shapes and motion everywhere follow it.

enum IconStyle {
  rounded('Rounded'),
  outlined('Outlined'),
  sharp('Sharp'),
  filled('Filled');

  const IconStyle(this.label);
  final String label;
}

/// Font families (Google Fonts, cached on the phone after the first use).
enum FontChoice {
  jakarta('Plus Jakarta Sans', 'Expressive'),
  inter('Inter', 'Like Apple SF'),
  notoSans('Noto Sans', 'Like Samsung One'),
  roboto('Roboto', 'Google Pixel'),
  dmSans('DM Sans', 'Clean & minimal'),
  manrope('Manrope', 'Modern'),
  outfit('Outfit', 'Geometric'),
  nunito('Nunito', 'Soft & friendly'),
  poppins('Poppins', 'Bold & round'),
  spaceGrotesk('Space Grotesk', 'Quirky'),
  lexend('Lexend', 'Very easy to read'),
  sora('Sora', 'Techy'),
  geist('Geist', 'Shadcn & Vercel'),
  cormorant('Cormorant Garamond', 'Classic serif headings'),

  /// The fonts given in [StudioBrand].
  brand('Brand font', 'Our brand');

  const FontChoice(this._family, this.note);
  final String _family;
  String get family => this == brand ? StudioBrand.current.fontName : _family;
  final String note;
}

/// Corner roundness: small / medium / large / extra-large radii.
enum CornerStyle {
  sharp('Sharp', 2, 4, 6, 8),
  shadcn('Shadcn', 6, 8, 12, 14),
  small('Small', 6, 10, 14, 18),
  medium('Medium', 8, 14, 20, 26),
  large('Large', 10, 16, 28, 36),
  extra('Extra round', 14, 22, 32, 40);

  const CornerStyle(this.label, this.sm, this.md, this.lg, this.xl);
  final String label;
  final double sm, md, lg, xl;
}

/// The shape of icon badges and shape buttons.
enum BadgeShape {
  expressive('Expressive'),
  squircle('Squircle'),
  circle('Circle'),
  rounded('Rounded square'),
  square('Square');

  const BadgeShape(this.label);
  final String label;
}

enum MotionStyle {
  bouncy('Bouncy', 'Springy, playful (Expressive)'),
  smooth('Smooth', 'Calm and fluid (One UI)'),
  ios('Fluid', 'Soft springs like iOS'),
  snappy('Snappy', 'Quick and crisp'),
  minimal('Minimal', 'Fades only'),
  off('Off', 'No animations');

  const MotionStyle(this.label, this.note);
  final String label;
  final String note;
}

enum CardStyle {
  filled('Filled'),
  outlined('Outlined'),
  elevated('Shadow'),
  glass('Glass'),
  soft('Soft'),
  brutal('Bold outline');

  const CardStyle(this.label);
  final String label;
}

/// The big card at the top of screens.
enum HeroStyle {
  expressive('Shapes'),
  solid('Solid'),
  gradient('Gradient'),
  glass('Glass'),
  outline('Outline'),
  brutal('Bold');

  const HeroStyle(this.label);
  final String label;
}

/// The bottom bar. Each style has its own indicator, motion and touch feel.
enum NavStyle {
  notched('Notched', 'Bar with a cut-out for the + button'),
  flat('Flat', 'Plain bar with a line on top'),
  floating('Floating', 'A floating rounded bar'),
  glass('Liquid Glass lens', 'iOS 26: a glass bubble stretches like jelly between tabs'),
  pill('Sliding pill', 'A coloured capsule slides; the label shows on the chosen tab'),
  bubble('Morphing bubble', 'A blob squashes and stretches as it moves'),
  curved('Curved dip', 'The bar dips under the chosen tab and the icon floats up'),
  dock('Magnifying dock', 'Icons grow under your finger as you slide across'),
  drop('Bouncing ball', 'A ball jumps in an arc to the chosen tab'),
  line('Stretchy line', 'A line on top stretches like a worm between tabs'),
  spotlight('Spotlight', 'A beam of light shines down on the chosen tab'),
  dot('Dot', 'Quiet: the icon fills in and a dot appears');

  const NavStyle(this.label, this.note);
  final String label;
  final String note;

  /// Bars that float above the content (the + button sits in their gap).
  bool get floats => this != notched && this != flat;
}

/// Text boxes (inputs) everywhere.
enum InputStyle {
  filled('Filled', 'Soft filled box'),
  outlined('Outlined', 'A thin border'),
  underline('Underline', 'Just a line under the text'),
  pill('Pill', 'Fully round boxes'),
  glass('Glass', 'Frosted see-through boxes'),
  soft('Soft', 'Pressed-in, neumorphic'),
  brutal('Bold', 'Thick black border and shadow');

  const InputStyle(this.label, this.note);
  final String label;
  final String note;
}

/// Switches, sliders, check boxes, chips and segmented buttons.
enum ControlStyle {
  material('Material', 'Android style'),
  ios('iOS', 'Green switches, thin sliders'),
  glass('Liquid Glass', 'Glass thumbs that bend light'),
  minimal('Minimal', 'Thin and quiet'),
  shadcn('Shadcn', 'Solid switches, squared tabs'),
  bold('Bold', 'Thick outlines, square');

  const ControlStyle(this.label, this.note);
  final String label;
  final String note;
}

enum ProgressStyle {
  expressive('Rounded with gap'),
  thick('Thick'),
  thin('Thin'),
  square('Square');

  const ProgressStyle(this.label);
  final String label;
}

/// The colours behind everything (backgrounds, text, money colours).
enum ColorPalette {
  standard('Standard', 'Neutral greys and whites'),
  brand('Brand', 'Our brand colours'),
  shadcn('Zinc', 'Shadcn black, white and zinc greys');

  const ColorPalette(this.label, this.note);
  final String label;
  final String note;
}

/// Everything about the look, on this phone.
@immutable
class UiStyle {
  const UiStyle({
    this.preset = 'expressive',
    this.icons = IconStyle.rounded,
    this.font = FontChoice.jakarta,
    this.corners = CornerStyle.large,
    this.badge = BadgeShape.expressive,
    this.motion = MotionStyle.bouncy,
    this.speed = 1,
    this.card = CardStyle.filled,
    this.hero = HeroStyle.expressive,
    this.nav = NavStyle.notched,
    this.input = InputStyle.filled,
    this.controls = ControlStyle.material,
    this.progress = ProgressStyle.expressive,
    this.textScale = 1,
    this.compact = false,
    this.boldText = false,
    this.frost = .5,
    this.tint = .35,
    this.depth = .5,
    this.blur = .5,
    this.refraction = true,
    this.reflections = true,
    this.ambient = true,
    this.decorations = true,
    this.palette = ColorPalette.standard,
    this.colorfulIcons = false,
  });

  /// Which preset this came from ('custom' once a part is changed).
  final String preset;
  final IconStyle icons;
  final FontChoice font;
  final CornerStyle corners;
  final BadgeShape badge;
  final MotionStyle motion;

  /// Animation speed: 0.5 (slow) … 1.5 (fast).
  final double speed;
  final CardStyle card;
  final HeroStyle hero;
  final NavStyle nav;
  final InputStyle input;
  final ControlStyle controls;
  final ProgressStyle progress;

  /// Text size multiplier (on top of the phone's own setting).
  final double textScale;
  final bool compact;
  final bool boldText;

  // Liquid Glass controls
  /// Frost (blur) 0…1.
  final double frost;

  /// How tinted the glass is 0…1.
  final double tint;

  /// How thick (deep) the glass is 0…1: more depth = stronger bending at the edges.
  final double depth;

  /// How blurry what's behind the glass looks 0…1.
  final double blur;

  /// Real refraction (bends what's behind). Off = lighter frosted glass.
  final bool refraction;

  /// Light reflections and specular edges.
  final bool reflections;

  /// Soft colour background behind screens (so glass has something to show).
  final bool ambient;

  /// Slowly turning shapes on top cards.
  final bool decorations;

  /// Background, text and money colours.
  final ColorPalette palette;

  /// Icons in their own colours (off: every icon follows the accent; money
  /// and warning colours always keep their meaning).
  final bool colorfulIcons;

  bool get usesGlass => card == CardStyle.glass || hero == HeroStyle.glass || nav == NavStyle.glass || input == InputStyle.glass || controls == ControlStyle.glass;
  bool get noMotion => motion == MotionStyle.off;

  /// The one used right now (set by the app before every build).
  static UiStyle current = const UiStyle();

  UiStyle copyWith({
    String? preset,
    IconStyle? icons,
    FontChoice? font,
    CornerStyle? corners,
    BadgeShape? badge,
    MotionStyle? motion,
    double? speed,
    CardStyle? card,
    HeroStyle? hero,
    NavStyle? nav,
    InputStyle? input,
    ControlStyle? controls,
    ProgressStyle? progress,
    double? textScale,
    bool? compact,
    bool? boldText,
    double? frost,
    double? tint,
    double? depth,
    double? blur,
    bool? refraction,
    bool? reflections,
    bool? ambient,
    bool? decorations,
    ColorPalette? palette,
    bool? colorfulIcons,
  }) =>
      UiStyle(
        preset: preset ?? 'custom',
        icons: icons ?? this.icons,
        font: font ?? this.font,
        corners: corners ?? this.corners,
        badge: badge ?? this.badge,
        motion: motion ?? this.motion,
        speed: speed ?? this.speed,
        card: card ?? this.card,
        hero: hero ?? this.hero,
        nav: nav ?? this.nav,
        input: input ?? this.input,
        controls: controls ?? this.controls,
        progress: progress ?? this.progress,
        textScale: textScale ?? this.textScale,
        compact: compact ?? this.compact,
        boldText: boldText ?? this.boldText,
        frost: frost ?? this.frost,
        tint: tint ?? this.tint,
        depth: depth ?? this.depth,
        blur: blur ?? this.blur,
        refraction: refraction ?? this.refraction,
        reflections: reflections ?? this.reflections,
        ambient: ambient ?? this.ambient,
        decorations: decorations ?? this.decorations,
        palette: palette ?? this.palette,
        colorfulIcons: colorfulIcons ?? this.colorfulIcons,
      );

  Map<String, Object> toJson() => {
        'preset': preset,
        'icons': icons.name,
        'font': font.name,
        'corners': corners.name,
        'badge': badge.name,
        'motion': motion.name,
        'speed': speed,
        'card': card.name,
        'hero': hero.name,
        'nav': nav.name,
        'input': input.name,
        'controls': controls.name,
        'progress': progress.name,
        'textScale': textScale,
        'compact': compact,
        'boldText': boldText,
        'frost': frost,
        'tint': tint,
        'depth': depth,
        'blur': blur,
        'refraction': refraction,
        'reflections': reflections,
        'ambient': ambient,
        'decorations': decorations,
        'palette': palette.name,
        'colorfulIcons': colorfulIcons,
      };

  static UiStyle fromJson(Map<String, dynamic> j) {
    T pick<T extends Enum>(List<T> values, Object? name, T fallback) => values.asNameMap()[name] ?? fallback;
    double dbl(Object? v, double d) => v is num ? v.toDouble() : d;
    bool flag(Object? v, bool d) => v is bool ? v : d;
    const d = UiStyle();
    return UiStyle(
      preset: j['preset'] as String? ?? 'expressive',
      icons: pick(IconStyle.values, j['icons'], d.icons),
      font: pick(FontChoice.values, j['font'], d.font),
      corners: pick(CornerStyle.values, j['corners'], d.corners),
      badge: pick(BadgeShape.values, j['badge'], d.badge),
      motion: pick(MotionStyle.values, j['motion'], d.motion),
      speed: dbl(j['speed'], 1).clamp(.5, 1.5),
      card: pick(CardStyle.values, j['card'], d.card),
      hero: pick(HeroStyle.values, j['hero'], d.hero),
      nav: pick(NavStyle.values, j['nav'], d.nav),
      input: pick(InputStyle.values, j['input'], d.input),
      controls: pick(ControlStyle.values, j['controls'], d.controls),
      progress: pick(ProgressStyle.values, j['progress'], d.progress),
      textScale: dbl(j['textScale'], 1).clamp(.85, 1.3),
      compact: flag(j['compact'], false),
      boldText: flag(j['boldText'], false),
      frost: dbl(j['frost'], .5).clamp(0, 1),
      tint: dbl(j['tint'], .35).clamp(0, 1),
      depth: dbl(j['depth'], .5).clamp(0, 1),
      blur: dbl(j['blur'], .5).clamp(0, 1),
      refraction: flag(j['refraction'], true),
      reflections: flag(j['reflections'], true),
      ambient: flag(j['ambient'], true),
      decorations: flag(j['decorations'], true),
      palette: pick(ColorPalette.values, j['palette'], d.palette),
      colorfulIcons: flag(j['colorfulIcons'], false),
    );
  }

  @override
  bool operator ==(Object other) => other is UiStyle && other.toJson().toString() == toJson().toString();
  @override
  int get hashCode => toJson().toString().hashCode;
}

/// A complete look you can pick in one tap.
class ThemePreset {
  const ThemePreset(this.id, this.name, this.description, this.style, this.preview);
  final String id;
  final String name;
  final String description;
  final UiStyle style;

  /// Colours for its preview card (background, surface, accent).
  final List<Color> preview;

  /// The app's own theme first, then the shared ones.
  static List<ThemePreset> get all {
    final b = StudioBrand.current;
    // A brand can use a shared theme as its own: that one then comes first.
    final own = shared.where((p) => p.id == b.style.preset).firstOrNull;
    if (own != null) return [own, ...shared.where((p) => p != own)];
    return [ThemePreset('brand', b.name, b.themeNote, b.style, [b.light.bg, b.light.surface, b.colors[b.accent] ?? b.colors.values.first]), ...shared];
  }

  /// Black and white with hairline borders, like shadcn/ui on the web.
  static const shadcn = UiStyle(
    preset: 'shadcn',
    icons: IconStyle.outlined,
    font: FontChoice.geist,
    corners: CornerStyle.shadcn,
    badge: BadgeShape.rounded,
    motion: MotionStyle.snappy,
    card: CardStyle.filled,
    hero: HeroStyle.solid,
    nav: NavStyle.flat,
    input: InputStyle.outlined,
    controls: ControlStyle.shadcn,
    progress: ProgressStyle.thick,
    ambient: false,
    decorations: false,
    palette: ColorPalette.shadcn,
  );

  static const shared = <ThemePreset>[
    ThemePreset(
      'shadcn',
      'Shadcn',
      'Like shadcn/ui: black, white and zinc, hairline borders, Geist type',
      shadcn,
      [Colors.white, Colors.white, Color(0xFF18181B)],
    ),
    ThemePreset(
      'expressive',
      'Expressive',
      'Material 3 Expressive: playful shapes, bold type, bouncy springs',
      UiStyle(),
      [Color(0xFFF7F5F2), Colors.white, Color(0xFFC8102E)],
    ),
    ThemePreset(
      'oneui',
      'One UI',
      'Samsung-style: calm, rounder, clean icons, smooth motion',
      UiStyle(
        preset: 'oneui',
        icons: IconStyle.outlined,
        font: FontChoice.notoSans,
        corners: CornerStyle.extra,
        badge: BadgeShape.squircle,
        motion: MotionStyle.smooth,
        card: CardStyle.filled,
        hero: HeroStyle.solid,
        nav: NavStyle.flat,
        input: InputStyle.pill,
        controls: ControlStyle.material,
        progress: ProgressStyle.thick,
        decorations: false,
      ),
      [Color(0xFFF2F2F7), Colors.white, Color(0xFF3E91FF)],
    ),
    ThemePreset(
      'glass',
      'Liquid Glass',
      'Apple-style glass that bends light, with frost and reflections',
      UiStyle(
        preset: 'glass',
        icons: IconStyle.outlined,
        font: FontChoice.inter,
        corners: CornerStyle.extra,
        badge: BadgeShape.squircle,
        motion: MotionStyle.ios,
        card: CardStyle.glass,
        hero: HeroStyle.glass,
        nav: NavStyle.glass,
        input: InputStyle.glass,
        controls: ControlStyle.glass,
        progress: ProgressStyle.thin,
        decorations: false,
      ),
      [Color(0xFFDCE7F7), Color(0x99FFFFFF), Color(0xFF0A84FF)],
    ),
    ThemePreset(
      'pixel',
      'Pixel',
      'Classic Material You, like Google Pixel phones',
      UiStyle(
        preset: 'pixel',
        icons: IconStyle.filled,
        font: FontChoice.roboto,
        corners: CornerStyle.medium,
        badge: BadgeShape.circle,
        motion: MotionStyle.smooth,
        card: CardStyle.elevated,
        hero: HeroStyle.gradient,
        nav: NavStyle.flat,
        input: InputStyle.outlined,
        controls: ControlStyle.material,
        progress: ProgressStyle.expressive,
        decorations: false,
      ),
      [Color(0xFFF8F1F6), Color(0xFFFFFBFE), Color(0xFF6750A4)],
    ),
    ThemePreset(
      'minimal',
      'Minimal',
      'Flat, hairline borders, quiet type, almost no motion',
      UiStyle(
        preset: 'minimal',
        icons: IconStyle.outlined,
        font: FontChoice.dmSans,
        corners: CornerStyle.small,
        badge: BadgeShape.circle,
        motion: MotionStyle.minimal,
        card: CardStyle.outlined,
        hero: HeroStyle.outline,
        nav: NavStyle.dot,
        input: InputStyle.underline,
        controls: ControlStyle.minimal,
        progress: ProgressStyle.thin,
        decorations: false,
      ),
      [Colors.white, Colors.white, Color(0xFF111111)],
    ),
    ThemePreset(
      'soft',
      'Soft',
      'Gentle neumorphic cards, round shapes, slow calm motion',
      UiStyle(
        preset: 'soft',
        icons: IconStyle.rounded,
        font: FontChoice.nunito,
        corners: CornerStyle.extra,
        badge: BadgeShape.circle,
        motion: MotionStyle.smooth,
        card: CardStyle.soft,
        hero: HeroStyle.gradient,
        nav: NavStyle.bubble,
        input: InputStyle.soft,
        controls: ControlStyle.ios,
        progress: ProgressStyle.thick,
        decorations: false,
      ),
      [Color(0xFFE9EDF2), Color(0xFFF0F3F7), Color(0xFF5B7CFA)],
    ),
    ThemePreset(
      'brutal',
      'Neo Brutal',
      'Bold black outlines, sharp corners, punchy snappy motion',
      UiStyle(
        preset: 'brutal',
        icons: IconStyle.sharp,
        font: FontChoice.spaceGrotesk,
        corners: CornerStyle.sharp,
        badge: BadgeShape.square,
        motion: MotionStyle.snappy,
        card: CardStyle.brutal,
        hero: HeroStyle.brutal,
        nav: NavStyle.flat,
        input: InputStyle.brutal,
        controls: ControlStyle.bold,
        progress: ProgressStyle.square,
        decorations: false,
      ),
      [Color(0xFFFFF7E0), Colors.white, Color(0xFFFF5A36)],
    ),
    ThemePreset(
      'aurora',
      'Aurora',
      'Colourful glow behind glass cards, floating bar, fluid motion',
      UiStyle(
        preset: 'aurora',
        icons: IconStyle.rounded,
        font: FontChoice.outfit,
        corners: CornerStyle.extra,
        badge: BadgeShape.squircle,
        motion: MotionStyle.ios,
        card: CardStyle.glass,
        hero: HeroStyle.gradient,
        nav: NavStyle.spotlight,
        input: InputStyle.glass,
        controls: ControlStyle.ios,
        progress: ProgressStyle.expressive,
        refraction: false,
        decorations: true,
      ),
      [Color(0xFF241B4A), Color(0x55FFFFFF), Color(0xFFB06CFF)],
    ),
    ThemePreset(
      'candy',
      'Candy',
      'Playful and round: a bouncing ball nav, pill boxes, big springs',
      UiStyle(
        preset: 'candy',
        icons: IconStyle.rounded,
        font: FontChoice.poppins,
        corners: CornerStyle.extra,
        badge: BadgeShape.expressive,
        motion: MotionStyle.bouncy,
        card: CardStyle.soft,
        hero: HeroStyle.expressive,
        nav: NavStyle.drop,
        input: InputStyle.pill,
        controls: ControlStyle.ios,
        progress: ProgressStyle.thick,
      ),
      [Color(0xFFFFF0F6), Colors.white, Color(0xFFFF4F9A)],
    ),
    ThemePreset(
      'ocean',
      'Ocean',
      'Calm blues: the bar dips under each tab, outlined boxes, fluid motion',
      UiStyle(
        preset: 'ocean',
        icons: IconStyle.outlined,
        font: FontChoice.manrope,
        corners: CornerStyle.large,
        badge: BadgeShape.squircle,
        motion: MotionStyle.ios,
        card: CardStyle.elevated,
        hero: HeroStyle.gradient,
        nav: NavStyle.curved,
        input: InputStyle.outlined,
        controls: ControlStyle.ios,
        progress: ProgressStyle.expressive,
        decorations: false,
      ),
      [Color(0xFFEAF4FB), Colors.white, Color(0xFF0077B6)],
    ),
    ThemePreset(
      'studio',
      'Studio',
      'Pro and tidy: a magnifying dock, minimal controls, crisp motion',
      UiStyle(
        preset: 'studio',
        icons: IconStyle.sharp,
        font: FontChoice.sora,
        corners: CornerStyle.medium,
        badge: BadgeShape.rounded,
        motion: MotionStyle.snappy,
        card: CardStyle.outlined,
        hero: HeroStyle.solid,
        nav: NavStyle.dock,
        input: InputStyle.outlined,
        controls: ControlStyle.minimal,
        progress: ProgressStyle.thin,
        decorations: false,
      ),
      [Color(0xFF121417), Color(0xFF1C1F24), Color(0xFF7DD3FC)],
    ),
  ];

  static ThemePreset? byId(String id) => all.where((p) => p.id == id).firstOrNull;

  /// Still being tried out: shown with a BETA tag.
  bool get beta => id == 'glass';
}
