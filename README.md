<p align="center"><img src="docs/icon.png" width="96" alt=""></p>

# Theme Studio

**One Flutter plugin that lets the people who use your app redesign it.** Themes, colours, fonts, shapes, cards, buttons, bars, motion, glass and backgrounds: everything can be changed on the phone, live, in your app's own brand. Your screens follow by themselves.

<p>
  <img src="docs/home.png" width="19%" alt="The Theme Studio app">
  <img src="docs/studio.png" width="19%" alt="Theme Studio, themes">
  <img src="docs/shapes.png" width="19%" alt="Theme Studio, shapes">
  <img src="docs/forest.png" width="19%" alt="An app in the Forest theme">
  <img src="docs/midnight.png" width="19%" alt="An app in the Midnight theme, in Dark mode">
</p>

- [Try it on your phone](#try-it-on-your-phone)
- [What is in it](#what-is-in-it)
- [Add it to your app](#add-it-to-your-app)
- [Your brand](#your-brand)
- [Use the theme in your screens](#use-the-theme-in-your-screens)
- [Elements](#elements)
- [Change the look from code](#change-the-look-from-code)
- [App icons people can choose](#app-icons-people-can-choose)
- [Work on the plugin](#work-on-the-plugin)
- [Licence](#licence)

## Try it on your phone

The **Theme Studio app** shows every theme and element, and example screens to judge them on.

1. Open the [latest release](https://github.com/SamSurya561/theme-studio/releases/latest) on your Android phone.
2. Download `app-arm64-v8a-release.apk` (right for almost every phone) and open it.
3. Allow the install when Android asks.

From then on the app finds new versions by itself, and after each update it shows what is new.

## What is in it

| | |
|---|---|
| **Themes** | 26 looks, one of them your own brand's, in five groups: clean, playful, nature, bold and classic. Shadcn, Material Expressive, One UI, Liquid Glass, Neo Brutal, Nord, Terminal, Editorial and more |
| **Colours** | Light, Dark, Auto and Sunset mode, AMOLED black, a picker with hex codes, another colour for Dark mode, 12 palettes, colour wash, high contrast |
| **Text** | 27 fonts, one for headings and one for text, size and letter spacing |
| **Shapes** | Corners, badges and icon styles |
| **Cards** | 9 kinds of cards and the large top card, with sliders for outline and shadow |
| **Controls** | Buttons, switches, sliders, text boxes and progress |
| **Bar** | 14 bottom bars |
| **Motion** | 8 ways to move, and how fast |
| **Background** | Glow, gradient, dots, grid, stripes, waves, rings, and Liquid Glass |

Also: a live sample that stays in view, undo and redo, *Surprise me*, favourites, and **theme codes**, a short text that carries a whole look to another phone or another app.

## Add it to your app

Needs Flutter 3.35 or newer. Made for and tested on Android.

**1.** In `pubspec.yaml`:

```yaml
dependencies:
  theme_studio:
    git:
      url: https://github.com/SamSurya561/theme-studio.git
      ref: v2.0.0
```

The `ref` keeps your app on that version until you change it, so an update never surprises you.

**2.** In `lib/main.dart`, name your brand and start:

```dart
import 'package:flutter/material.dart';
import 'package:theme_studio/theme_studio.dart';

Future<void> main() async => runApp(await ThemeStudio.start(
      brand: const StudioBrand(
        appName: 'Blue Cafe',
        colors: {'Cafe Blue': Color(0xFF123456), 'Cafe Sand': Color(0xFFE0C080)},
        darkAccent: 'Cafe Sand',
      ),
      child: const StudioApp(home: HomePage()),
    ));
```

`StudioApp` is a `MaterialApp` that follows the chosen look. The choices are saved on the phone.

**3.** Open the settings from anywhere:

```dart
Navigator.push(context, MaterialPageRoute(builder: (_) => const AppearanceScreen())); // the short version
Navigator.push(context, MaterialPageRoute(builder: (_) => const ThemeStudioScreen())); // everything
Navigator.push(context, MaterialPageRoute(builder: (_) => const ThemeStudioScreen(tab: StudioTab.colours)));
```

That is all.

## Your brand

Only `appName` and `colors` are needed. The rest of `StudioBrand`:

| Option | What it does |
|---|---|
| `appName`, `themeName`, `themeNote` | Names shown in Theme Studio |
| `colors` | Your colours. They come first in the picker; the first is the default |
| `accent`, `darkAccent` | The default colour in Light and in Dark mode |
| `light`, `dark` (`BrandPalette`) | Page, card, text and line colours |
| `headingFont`, `bodyFont`, `fontName` | Your fonts, from [google_fonts](https://pub.dev/packages/google_fonts) |
| `style` (`UiStyle`) | The look the app starts with, or a ready one: `ThemePreset.shadcn` |
| `bands` | Gradients of the large top cards |
| `logo`, `logoFull`, `logoWays` | The logo, and the icons to pick from |

Without a `logo`, the first letter of the app's name is used and the icon page is hidden.

Fonts are fetched from Google Fonts the first time they are used. To have them without internet, put the font files in your app's assets.

## Use the theme in your screens

```dart
context.t.accent            // colours: accent, onAccent, bg, surface, surfaceAlt, ink, muted, line, good, bad…
context.text.titleLarge     // text styles
UiIcons.home                // icons in the chosen style
readableOn(color, bg)       // that colour, made readable on a background
```

Normal Material widgets (`FilledButton`, `TextField`, `Switch`, dialogs…) follow the theme by themselves.

## Elements

See each one live, with its name, on the **Elements** page of the app.

| For | Use |
|---|---|
| Cards | `AppCard`, `HeroCard`, `StatCard`, `ChoiceCard`, `GlassSurface` |
| Buttons | `AppButton` (primary, tonal, outline, ghost, danger), `ShapeButton`, `FloatingToolbar` |
| Labels | `AppTag`, `CountBadge`, `SymbolBadge`, `AvatarGroup`, `SectionHeader` |
| Messages | `AppAlert`, `EmptyState`, `toast`, `confirm` |
| Pop-ups | `showAppSheet`, `showFormSheet`, `showAppDialog`, `AppPopupMenu` |
| Input | `AppSelect`, `SearchBox`, `AppSwitch`, `AppSwitchTile`, `AppSlider`, `PillTabs`, `NumberStepper`, `RatingBar` |
| Progress | `ProgressRing`, `WavyProgress`, `StepsBar`, `ExpressiveLoader`, `Skeleton`, `PageDots` |
| Data | `Sparkline`, `StatCard`, `TimelineTile`, `AppAccordion` |
| Navigation | `AppNavBar`, `SwipeTabs`, `FadeIndexedStack` |
| Motion | `Reveal`, `Pressable`, `Shake`, `Floating`, `SpinningShape` |

```dart
AppCard(
  child: Row(children: [
    SymbolBadge(icon: UiIcons.restaurant, color: context.t.accent),
    const SizedBox(width: 12),
    const Expanded(child: Text('Lunch')),
    const AppTag('Paid', tone: Tone.success),
  ]),
)

AppButton('Save', icon: UiIcons.check_circle, wide: true, onPressed: save)
```

## Change the look from code

```dart
// With Riverpod's ref:
ref.read(uiStyleProvider.notifier).applyPreset(ThemePreset.byId('forest')!);

// A look of your own, for StudioBrand(style: …):
const UiStyle(
  palette: ColorPalette.nord,
  font: FontChoice.outfit,
  corners: CornerStyle.large,
  card: CardStyle.tinted,
  nav: NavStyle.island,
  backdrop: BackdropStyle.waves,
)

// From a theme code that somebody copied:
final look = LookCode.decode(text); // null when it is not a theme code
```

## App icons people can choose

1. Write an `icons.json` (the format is at the top of `tool/make_icons.py`).
2. Run `python tool/make_icons.py <app folder> icons.json`.
3. In `AndroidManifest.xml`, name the activity `.AppActivity`, remove its launcher `<intent-filter>`, and paste `icon_aliases.xml` below it. Rename the Kotlin class to `AppActivity` too.
4. Give the brand `logo:` and `logoWays: iconWays` (from `lib/icon_ways.dart`).

## Work on the plugin

```
lib/src/theme/      colours, fonts, ready themes, what a look is made of
lib/src/widgets/    elements, cards, bars, glass
lib/src/screens/    Theme Studio and Appearance
lib/src/services/   saving the look, theme codes, favourites
lib/src/motion/     how things move
app/                the Theme Studio app
```

```bash
flutter analyze && flutter test            # the plugin
cd app && flutter analyze && flutter test  # the app
cd app && flutter run                      # try your changes
```

**A new version:** raise `version` in `pubspec.yaml` and `app/pubspec.yaml`, write what is new at the top of [CHANGELOG.md](CHANGELOG.md), commit, push, and run `bash app/tools/release.sh`. It builds the app, tags the version and puts both on GitHub. The release key (`app/android/key.properties` and `app/android/keys/`) is not in this repository; without it, the app is built with a test key.

Found a problem or have an idea? [Open an issue](https://github.com/SamSurya561/theme-studio/issues).

## Licence

[MIT](LICENSE) © 2026 [SamSurya561](https://github.com/SamSurya561). Use it in any app, free or paid; keep the licence text with it.

Fonts and packages that Theme Studio uses have their own open licences. Names such as One UI, iOS and shadcn/ui only describe a style; this project is not connected to their owners.
