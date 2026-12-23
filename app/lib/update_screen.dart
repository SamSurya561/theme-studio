import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:theme_studio/theme_studio.dart';

import 'news.dart';
import 'updater.dart';

class UpdateScreen extends ConsumerStatefulWidget {
  const UpdateScreen({super.key});
  @override
  ConsumerState<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends ConsumerState<UpdateScreen> {
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    final ctrl = ref.read(updateProvider.notifier);
    _life = AppLifecycleListener(onResume: ctrl.resumed);
    Future.microtask(() {
      if (ref.read(updateProvider).step == UpdateStep.idle) ctrl.check();
    });
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(updateProvider);
    final ctrl = ref.read(updateProvider.notifier);
    final on = HeroCard.textOn(context);
    final (icon, title, note) = switch (u) {
      _ when u.step == UpdateStep.checking => (UiIcons.sync_, 'Looking for updates…', 'You have ${u.installed}'),
      _ when u.hasUpdate => (UiIcons.system_update, 'Version ${u.latest!.version}', 'You have ${u.installed}'),
      _ when u.checked != null => (UiIcons.verified, 'You are up to date', 'Version ${u.installed}'),
      _ => (UiIcons.system_update, 'Version ${u.installed}', 'Installed on this phone'),
    };
    return Scaffold(
      appBar: AppBar(
        title: const Text('App update'),
        actions: [IconButton(tooltip: 'Check now', onPressed: u.step == UpdateStep.idle ? ctrl.check : null, icon: Icon(UiIcons.refresh))],
      ),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.viewPaddingOf(context).bottom + 24), children: [
        HeroCard(
          child: Row(children: [
            Icon(icon, size: 36, color: on),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.text.titleLarge?.copyWith(color: on)),
                Text(note, style: context.text.bodySmall?.copyWith(color: on)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        if (u.problem != null) ...[AppAlert(title: u.problem!, tone: Tone.danger), const SizedBox(height: 14)],
        if (u.step == UpdateStep.downloading) ...[
          WavyProgress(value: u.progress),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('${(u.progress * 100).round()}% downloaded', style: context.text.bodySmall)),
            AppButton('Stop', kind: AppButtonKind.ghost, small: true, onPressed: ctrl.stop),
          ]),
        ] else if (u.step == UpdateStep.ready)
          AppButton('Install', icon: UiIcons.install_mobile, wide: true, onPressed: ctrl.install)
        else if (u.hasUpdate)
          AppButton('Download and install', icon: UiIcons.download, wide: true, onPressed: ctrl.download),
        if (u.hasUpdate) ...[
          const SectionHeader("What's new"),
          AppCard(child: NewsList(parseChangelog('## ${u.latest!.version}\n${u.latest!.notes}').first)),
        ],
        const SizedBox(height: 14),
        AppCard(
          padding: EdgeInsets.zero,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NewsScreen())),
          child: ListTile(leading: Icon(UiIcons.history), title: const Text('Every version'), subtitle: const Text('What each one brought'), trailing: Icon(UiIcons.chevron_right)),
        ),
      ]),
    );
  }
}
