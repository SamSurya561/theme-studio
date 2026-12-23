import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme_studio/theme_studio.dart';
import 'package:theme_studio_app/elements.dart';
import 'package:theme_studio_app/examples.dart';
import 'package:theme_studio_app/home.dart';
import 'package:theme_studio_app/main.dart';
import 'package:theme_studio_app/news.dart';
import 'package:theme_studio_app/updater.dart';

Map<String, dynamic> release(String tag, {List<String> files = const ['app-arm64-v8a-release.apk'], bool draft = false}) => {
      'tag_name': tag,
      'draft': draft,
      'body': '- New',
      'assets': [
        for (final f in files) {'name': f, 'browser_download_url': 'https://example.com/$f', 'size': 10, 'digest': 'sha256:${'a' * 64}'},
      ],
    };

void main() {
  String versionIn(String file) => RegExp(r'^version: *([\d.]+)', multiLine: true).firstMatch(File(file).readAsStringSync())![1]!;

  test('the app has the version of the plugin, and the changelog tells about it', () {
    expect(versionIn('pubspec.yaml'), versionIn('../pubspec.yaml'));
    final news = parseChangelog(File('../CHANGELOG.md').readAsStringSync());
    expect(news.first.version, versionIn('../pubspec.yaml'));
    expect(news.first.lines, isNotEmpty);
    expect(news.map((n) => n.version), containsAll(['1.1.0', '1.0.1', '1.0.0']));
  });

  test('newer versions are found', () {
    expect(compareVersions('1.10.0', '1.9.2'), greaterThan(0));
    expect(compareVersions('v2.0.0', '2.0.0+7'), 0);
    expect(compareVersions('2.0', '2.0.1'), lessThan(0));
  });

  test('a release is read; drafts and releases without the app are not', () {
    final r = Release.fromJson(release('v2.1.0', files: ['app-arm64-v8a-release.apk', 'app-x86_64-release.apk', 'notes.txt']))!;
    expect((r.version, r.files.length, r.files.first.sha256), ('2.1.0', 2, 'a' * 64));
    expect(r.fileFor(['x86_64', 'arm64-v8a'])!.name, contains('x86_64'));
    expect(r.fileFor(['mips']), isNull);
    expect(Release.fromJson(release('v2.1.0', draft: true)), isNull);
    expect(Release.fromJson(release('v1.0.1', files: [])), isNull);
    expect(Release.fromJson(release('nightly')), isNull);
  });

  testWidgets('every page fits a small phone, in every theme, day and night', (tester) async {
    tester.view.physicalSize = const Size(360, 5200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    StudioBrand.current = brand;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final box = ProviderContainer(overrides: [
      prefsProvider.overrideWithValue(prefs),
      newsProvider.overrideWith((ref) async => [(version: '9.9.9', lines: ['One **bold** line with `code`'])]),
    ]);
    addTearDown(box.dispose);
    for (final p in ThemePreset.all) {
      for (final mode in Brightness.values) {
        tester.platformDispatcher.platformBrightnessTestValue = mode;
        box.read(uiStyleProvider.notifier).set(p.style);
        box.read(settingsProvider.notifier).setAccent(p.accent ?? 'Studio Violet');
        for (final page in [HomePage(open: (_) {}), const ElementsPage(), const ExamplesPage()]) {
          await tester.pumpWidget(UncontrolledProviderScope(
            container: box,
            child: StudioApp(key: UniqueKey(), home: page),
          ));
          await tester.pump(const Duration(milliseconds: 600));
          expect(tester.takeException(), isNull, reason: '${p.name} ${mode.name} ${page.runtimeType}');
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
