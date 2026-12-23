import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:theme_studio/theme_studio.dart';

// Updates from this project's GitHub releases. They are public: no account
// and no token.

const updateRepo = 'SamSurya561/theme-studio';
const _channel = MethodChannel('theme.studio/updater');

/// 1.10.0 is newer than 1.9.2.
int compareVersions(String a, String b) {
  List<int> n(String v) => [for (final m in RegExp(r'\d+').allMatches(v.split('+').first).take(3)) int.parse(m[0]!)];
  final x = n(a), y = n(b);
  for (var i = 0; i < 3; i++) {
    final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
    if (d != 0) return d;
  }
  return 0;
}

@immutable
class AppFile {
  const AppFile({required this.name, required this.url, required this.size, this.sha256});
  final String name, url;
  final int size;
  final String? sha256;
}

@immutable
class Release {
  const Release({required this.version, required this.notes, required this.files});
  final String version, notes;
  final List<AppFile> files;

  /// Null for a draft, or a release without the app in it.
  static Release? fromJson(Map<String, dynamic> j) {
    final tag = '${j['tag_name'] ?? ''}';
    if (j['draft'] == true || j['prerelease'] == true || !RegExp(r'^v?\d+\.\d+').hasMatch(tag)) return null;
    final files = [
      for (final a in j['assets'] as List? ?? const [])
        if ('${a['name']}'.endsWith('.apk'))
          AppFile(
            name: a['name'] as String,
            url: a['browser_download_url'] as String,
            size: a['size'] as int,
            sha256: RegExp(r'^sha256:([0-9a-f]{64})$').firstMatch('${a['digest'] ?? ''}'.toLowerCase())?[1],
          ),
    ];
    return files.isEmpty ? null : Release(version: tag.replaceFirst('v', ''), notes: '${j['body'] ?? ''}'.trim(), files: files);
  }

  /// The file for this phone's processor.
  AppFile? fileFor(List<String> abis) {
    for (final abi in abis) {
      for (final f in files) {
        if (f.name.contains(abi)) return f;
      }
    }
    return null;
  }
}

enum UpdateStep { idle, checking, downloading, ready }

@immutable
class UpdateState {
  const UpdateState({this.step = UpdateStep.idle, this.installed = '', this.latest, this.progress = 0, this.path, this.problem, this.checked});
  final UpdateStep step;
  final String installed;
  final Release? latest;
  final double progress;
  final String? path, problem;
  final DateTime? checked;

  bool get hasUpdate => latest != null && installed.isNotEmpty && compareVersions(latest!.version, installed) > 0;

  UpdateState copyWith({UpdateStep? step, String? installed, Release? latest, double? progress, String? path, String? Function()? problem, DateTime? checked}) => UpdateState(
        step: step ?? this.step,
        installed: installed ?? this.installed,
        latest: latest ?? this.latest,
        progress: progress ?? this.progress,
        path: path ?? this.path,
        problem: problem == null ? this.problem : problem(),
        checked: checked ?? this.checked,
      );
}

class _Problem implements Exception {
  const _Problem(this.text);
  final String text;
}

class UpdateCtrl extends Notifier<UpdateState> {
  http.Client? _client;
  bool _waitingForPermission = false;

  @override
  UpdateState build() => const UpdateState();

  Future<void> _own() async {
    if (state.installed.isEmpty) state = state.copyWith(installed: (await PackageInfo.fromPlatform()).version);
  }

  /// When the app opens: at most every few hours, and quiet about problems.
  Future<void> checkIfDue() async {
    await _own();
    final last = ref.read(prefsProvider).getInt('updateChecked') ?? 0;
    if (DateTime.now().millisecondsSinceEpoch - last < const Duration(hours: 3).inMilliseconds) return;
    await check();
    if (state.problem != null) state = state.copyWith(problem: () => null);
  }

  Future<void> check() async {
    if (state.step == UpdateStep.checking || state.step == UpdateStep.downloading) return;
    await _own();
    state = state.copyWith(step: UpdateStep.checking, problem: () => null);
    try {
      final res = await http
          .get(Uri.parse('https://api.github.com/repos/$updateRepo/releases?per_page=20'), headers: const {'Accept': 'application/vnd.github+json', 'User-Agent': 'theme-studio-app'})
          .timeout(const Duration(seconds: 20));
      if (res.statusCode == 403 || res.statusCode == 429) throw const _Problem('Too many checks from this network. Try again in an hour.');
      if (res.statusCode != 200) throw _Problem('GitHub answered with an error (${res.statusCode}). Try again later.');
      final all = [for (final j in jsonDecode(res.body) as List) ?Release.fromJson(j as Map<String, dynamic>)]..sort((a, b) => compareVersions(b.version, a.version));
      final now = DateTime.now();
      await ref.read(prefsProvider).setInt('updateChecked', now.millisecondsSinceEpoch);
      state = state.copyWith(step: UpdateStep.idle, latest: all.firstOrNull, checked: now);
      if (!state.hasUpdate) await _tidy();
    } on _Problem catch (e) {
      _fail(e.text);
    } on TimeoutException {
      _fail('GitHub took too long to answer. Try again.');
    } on http.ClientException {
      _fail('No internet connection.');
    } on SocketException {
      _fail('No internet connection.');
    } catch (e) {
      debugPrint('update check: $e');
      _fail('Could not look for updates.');
    }
  }

  void _fail(String why) => state = state.copyWith(step: UpdateStep.idle, problem: () => why);

  Future<Directory> _dir() async => Directory('${(await getTemporaryDirectory()).path}/updates').create(recursive: true);

  /// Installers of older versions are not needed any more.
  Future<void> _tidy() async {
    try {
      await for (final f in (await _dir()).list()) {
        await f.delete();
      }
    } catch (_) {}
  }

  Future<void> download() async {
    final release = state.latest;
    if (release == null || state.step == UpdateStep.downloading) return;
    state = state.copyWith(step: UpdateStep.downloading, progress: 0, problem: () => null);
    final client = _client = http.Client();
    IOSink? sink;
    try {
      final file = release.fileFor([...?await _channel.invokeListMethod<String>('abis')]);
      if (file == null) throw const _Problem('This version has no file for your phone.');
      final to = File('${(await _dir()).path}/theme-studio-${release.version}.apk');
      if (!await _good(to, file)) {
        await _tidy();
        final res = await client.send(http.Request('GET', Uri.parse(file.url))).timeout(const Duration(seconds: 30));
        if (res.statusCode != 200) throw _Problem('The download failed (${res.statusCode}).');
        sink = to.openWrite();
        var got = 0, shown = 0;
        await for (final bytes in res.stream.timeout(const Duration(seconds: 30))) {
          sink.add(bytes);
          got += bytes.length;
          final percent = got * 100 ~/ file.size;
          if (percent != shown) state = state.copyWith(progress: (shown = percent) / 100);
        }
        await sink.close();
        sink = null;
        if (!await _good(to, file)) {
          await to.delete();
          throw const _Problem('The download was damaged. Please try again.');
        }
      }
      state = state.copyWith(step: UpdateStep.ready, path: to.path);
      await install();
    } on _Problem catch (e) {
      _fail(e.text);
    } catch (e) {
      debugPrint('update download: $e');
      _fail(_client == null ? 'Stopped.' : 'The connection was lost. Try again.');
    } finally {
      await sink?.close();
      client.close();
      _client = null;
    }
  }

  void stop() {
    final c = _client;
    _client = null;
    c?.close();
  }

  Future<bool> _good(File f, AppFile want) async {
    if (!await f.exists() || await f.length() != want.size) return false;
    return want.sha256 == null || (await sha256.bind(f.openRead()).first).toString() == want.sha256;
  }

  /// Opens Android's installer, or first the page where it is allowed.
  Future<void> install() async {
    if (state.path == null) return;
    if (await _channel.invokeMethod<bool>('canInstall') != true) {
      _waitingForPermission = true;
      await _channel.invokeMethod('openInstallSettings');
      return;
    }
    _waitingForPermission = false;
    try {
      await _channel.invokeMethod('install', {'path': state.path});
    } on PlatformException {
      _fail('Could not open the installer.');
    }
  }

  /// Back from the settings page: go on.
  Future<void> resumed() async {
    if (_waitingForPermission && await _channel.invokeMethod<bool>('canInstall') == true) await install();
  }
}

final updateProvider = NotifierProvider<UpdateCtrl, UpdateState>(UpdateCtrl.new);
