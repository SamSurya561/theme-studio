import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:theme_studio/theme_studio.dart';

/// One version in CHANGELOG.md.
typedef VersionNews = ({String version, List<String> lines});

/// The changelog as versions, newest first. Lines that are not a "- point" are
/// kept as plain sentences.
List<VersionNews> parseChangelog(String text) {
  final out = <VersionNews>[];
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.startsWith('## ')) {
      out.add((version: line.substring(3).trim(), lines: []));
    } else if (out.isNotEmpty && line.isNotEmpty) {
      out.last.lines.add(line.startsWith('- ') ? line.substring(2) : line);
    }
  }
  return out;
}

/// The plugin's own changelog, packed into the app: works without internet.
final newsProvider = FutureProvider<List<VersionNews>>((ref) async => parseChangelog(await rootBundle.loadString('packages/theme_studio/CHANGELOG.md')));

/// Text with **bold** and `code` parts.
class RichLine extends StatelessWidget {
  const RichLine(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Text.rich(TextSpan(children: [
      for (final m in RegExp(r'\*\*(.+?)\*\*|`(.+?)`|([^*`]+|[*`])').allMatches(text))
        TextSpan(
          text: m[1] ?? m[2] ?? m[3],
          style: m[1] != null
              ? const TextStyle(fontWeight: FontWeight.w800)
              : m[2] != null
                  ? TextStyle(color: readableOn(t.accent, t.bg), fontWeight: FontWeight.w600)
                  : null,
        ),
    ]), style: context.text.bodyMedium);
  }
}

class NewsList extends StatelessWidget {
  const NewsList(this.news, {super.key});
  final VersionNews news;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final l in news.lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.only(top: 2, right: 10), child: Icon(UiIcons.auto_awesome, size: 16, color: readableOn(context.t.accent, context.t.bg))),
              Expanded(child: RichLine(l)),
            ]),
          ),
      ]);
}

/// Every version and what it brought.
class NewsScreen extends ConsumerWidget {
  const NewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(newsProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text("What's new")),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.viewPaddingOf(context).bottom + 24), children: [
        for (final (i, n) in all.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppAccordion(title: 'Version ${n.version}', open: i == 0, child: NewsList(n)),
          ),
      ]),
    );
  }
}

/// After an update: what is new, once.
Future<void> showNewsOnce(BuildContext context, WidgetRef ref) async {
  final version = (await PackageInfo.fromPlatform()).version;
  final prefs = ref.read(prefsProvider);
  final seen = prefs.getString('newsSeen');
  await prefs.setString('newsSeen', version);
  // A new phone sees the app first, not a list of changes.
  if (seen == null || seen == version || !context.mounted) return;
  final all = await ref.read(newsProvider.future);
  final news = all.where((n) => n.version == version).firstOrNull;
  if (news == null || !context.mounted) return;
  await showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('New in version $version', style: context.text.headlineSmall),
          const SizedBox(height: 14),
          NewsList(news),
          const SizedBox(height: 8),
          AppButton('Try it', wide: true, onPressed: () => Navigator.pop(context)),
        ]),
      ),
    ),
  );
}
