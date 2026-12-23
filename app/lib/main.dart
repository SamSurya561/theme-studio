import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:theme_studio/theme_studio.dart';

import 'elements.dart';
import 'examples.dart';
import 'home.dart';
import 'news.dart';
import 'updater.dart';

const brand = StudioBrand(
  appName: 'Theme Studio',
  themeName: 'Studio',
  themeNote: 'Violet, round and lively',
  colors: {'Studio Violet': Color(0xFF5B3DF5), 'Studio Pink': Color(0xFFE0447C), 'Studio Mint': Color(0xFF0E8F78)},
  logo: 'assets/logo.png',
  light: BrandPalette(
    bg: Color(0xFFF6F4FD),
    surface: Colors.white,
    surfaceAlt: Color(0xFFECE8FB),
    ink: Color(0xFF1A1533),
    muted: Color(0xFF625C7D),
    line: Color(0xFFE0DBF3),
  ),
  dark: BrandPalette(
    bg: Color(0xFF0F0C1C),
    surface: Color(0xFF1A162B),
    surfaceAlt: Color(0xFF262040),
    ink: Color(0xFFF3F0FF),
    muted: Color(0xFFA8A0C8),
    line: Color(0xFF322B50),
    good: Color(0xFF4ADE80),
    bad: Color(0xFFF87171),
    info: Color(0xFF7CB3FF),
    warning: Color(0xFFFBBF24),
  ),
  style: UiStyle(preset: 'brand', palette: ColorPalette.brand, font: FontChoice.outfit, corners: CornerStyle.large, nav: NavStyle.pill, hero: HeroStyle.mesh),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(await ThemeStudio.start(brand: brand, child: const StudioApp(home: Shell())));
}

/// The four pages and the bar below them.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});
  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int _i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await showNewsOnce(context, ref);
      if (mounted) await ref.read(updateProvider.notifier).checkIfDue();
    });
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _i == 0,
        onPopInvokedWithResult: (popped, _) => popped ? null : setState(() => _i = 0),
        child: withAmbient(Scaffold(
          extendBody: true,
          body: FadeIndexedStack(index: _i, children: [
            HomePage(open: (i) => setState(() => _i = i)),
            const ElementsPage(),
            const ExamplesPage(),
            const ThemeStudioScreen(),
          ]),
          bottomNavigationBar: AppNavBar(
            index: _i,
            onSelect: (i) => setState(() => _i = i),
            items: [
              NavEntry(UiIcons.home, 'Home'),
              NavEntry(UiIcons.interests, 'Elements'),
              NavEntry(UiIcons.phone_android, 'Screens'),
              NavEntry(UiIcons.palette, 'Studio'),
            ],
          ),
        )),
      );
}
