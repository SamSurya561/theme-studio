# Theme Studio

One plugin that gives any Flutter app the full **Theme Studio** and **Appearance** settings, in that app's own brand.

- **Theme Studio:** ready themes, mix and match (icons, fonts, corners, badges, cards, buttons, text boxes, progress, navigation bar, animations, Liquid Glass), *Surprise me*, favourites.
- **Appearance:** Light, Dark, Auto and Sunset mode, AMOLED black, colour picker with hex codes, a different colour in Dark mode.
- **App icon & logo:** change the launcher icon and the logo's colours.
- **Widgets that follow the theme:** cards, sheets, menus, switches, sliders, dialogs, navigation bars, top cards.

Android. Private: used by ARK Caterers apps.

## Add it to an app

**1.** In `pubspec.yaml`:

```yaml
dependencies:
  theme_studio:
    git:
      url: https://github.com/SamSurya561/theme-studio.git
      ref: v1.0.1
```

**2.** In `lib/main.dart`, describe the brand and start:

```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:theme_studio/theme_studio.dart';

Future<void> main() async => runApp(await ThemeStudio.start(
      brand: StudioBrand(
        appName: 'Blue Cafe',
        colors: const {'Cafe Blue': Color(0xFF123456), 'Cafe Sand': Color(0xFFE0C080)},
        darkAccent: 'Cafe Sand',
        headingFont: GoogleFonts.playfairDisplay,
        bodyFont: GoogleFonts.mulish,
        fontName: 'Playfair Display',
      ),
      child: const StudioApp(home: HomePage()),
    ));
```

**3.** Open the screens from your settings page:

```dart
Navigator.push(context, MaterialPageRoute(builder: (_) => const AppearanceScreen()));   // has a link to Theme Studio
Navigator.push(context, MaterialPageRoute(builder: (_) => const ThemeStudioScreen()));
```

That is all. Only `appName` and `colors` are required.

## Brand options (`StudioBrand`)

| Option | What it does |
|---|---|
| `appName`, `themeName`, `themeNote` | Names shown in Theme Studio |
| `colors` | The brand's colours. They come first in the colour picker; the first is the default |
| `accent`, `darkAccent` | Default colour in Light and in Dark mode |
| `light`, `dark` (`BrandPalette`) | Page, card, text and line colours |
| `headingFont`, `bodyFont`, `fontName` | Google Fonts. Put the font files in the app's assets to have them without internet |
| `style` (`UiStyle`) | The default look: corners, cards, bar, motion… Or a shared theme: `ThemePreset.shadcn` |
| `bands` | Gradients of the large top cards |
| `logo`, `logoFull`, `logoWays` | The logo, and the icons to pick from |

Without a `logo`, the first letter of the app's name is used and the icon page is hidden.

## Use the theme in your screens

```dart
context.t.accent      // colours: accent, bg, surface, ink, muted, line, credit, debit…
context.text.titleLarge
AppCard(child: ...)   HeroCard(child: ...)   SymbolBadge(icon: UiIcons.home, color: context.t.accent)
showAppSheet(context: context, builder: ...)   confirm(context, ...)   toast(context, 'Saved')
AppNavBar(...)        UiIcons.home            // icons follow the chosen icon style
```

## App icons

1. Write an `icons.json` (the format is at the top of `tool/make_icons.py`).
2. Run `python tool/make_icons.py <app folder> icons.json`.
3. In `AndroidManifest.xml`, name the activity `.AppActivity`, remove its launcher `<intent-filter>`, and paste `icon_aliases.xml` below it. Rename the Kotlin class to `AppActivity` too.
4. Give the brand `logo:` and `logoWays: iconWays` (from `lib/icon_ways.dart`).

## Change the plugin

```bash
flutter analyze && flutter test
```

Raise `version` in `pubspec.yaml`, note it in `CHANGELOG.md`, commit, then tag it: `git tag v1.0.1 && git push --tags`. An app moves to the new version when its `ref:` is changed, so an update never breaks another app by surprise.
