import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/app_exception.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';
import '../models/settings_models.dart';
import '../providers/settings_provider.dart';

/// Shows the last backup and lets the owner run one.
class BackupStatusScreen extends StatelessWidget {
  const BackupStatusScreen({super.key});

  /// Starts a backup and reports the result.
  Future<void> _run(BuildContext context) async {
    final s = context.read<SettingsProvider>();
    try {
      await s.backUpNow();
      if (context.mounted) AppToast.show(context, 'Backed up just now');
    } on AppException catch (e) {
      if (context.mounted) AppToast.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    final latest = s.backups.isEmpty ? null : s.backups.first;
    final successful = s.backups.where((b) => b.outcome == BackupOutcome.success).firstOrNull;
    final fresh = s.justBackedUp;
    final headline = fresh
        ? 'Backed up just now'
        : successful != null
            ? 'Backup available'
            : 'No successful backup';
    final detail = fresh
        ? 'Everything was saved by the server'
        : successful != null
            ? 'Last successful backup ${AppDates.dayTime(successful.at).toLowerCase()}'
            : latest == null
                ? 'Run a backup to save current data'
                : 'Latest backup failed Â· ${AppDates.dayTime(latest.at).toLowerCase()}';

    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Backup status', backFallback: Routes.more),
      children: [
        if (s.isLoading)
          const SkeletonRows(count: 3)
        else if (s.hasError)
          ErrorState(onRetry: s.load)
        else ...[
          if (s.isBackingUp)
            const AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    IconBox(AppIcons.cloud, tone: IconTone.blue, iconSize: 22),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Backing up your data...', style: AppText.heading),
                        Text('Please keep the app open', style: AppText.caption),
                      ]),
                    ),
                  ]),
                  SizedBox(height: 12),
                  Skeleton(height: 10),
                  SizedBox(height: 12),
                  FractionallySizedBox(widthFactor: .7, child: Skeleton(height: 10)),
                ],
              ),
            )
          else
            HeroCard(
              child: Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(color: Color(0x2EFFFFFF), shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: AppIcon(successful != null ? AppIcons.check : AppIcons.alert, size: 26, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(headline, style: AppText.barTitle.copyWith(color: Colors.white)),
                    Text(
                      detail,
                      style: const TextStyle(fontSize: 13, color: Color(0xE6FFFFFF)),
                    ),
                  ]),
                ),
              ]),
            ),
          const SectionHeader('Recent backups'),
          ListCard(children: [
            for (final b in s.backups.take(5))
              ListRow(
                leading: IconBox(b.outcome == BackupOutcome.success ? AppIcons.check : AppIcons.alert,
                    tone: b.outcome == BackupOutcome.success ? IconTone.green : IconTone.red),
                title: AppDates.dayTime(b.at),
                subtitle: b.note,
                trailing: switch (b.outcome) {
                  BackupOutcome.success => const StatusBadge('Success', BadgeTone.done),
                  BackupOutcome.retried => const StatusBadge('Retried', BadgeTone.pending),
                  BackupOutcome.failed => const StatusBadge('Failed', BadgeTone.cancelled),
                },
              ),
          ]),
          AppButton(label: s.isBackingUp ? 'Backing up...' : 'Back up now', icon: AppIcons.download, onPressed: s.isBackingUp ? null : () => _run(context)),
        ],
      ],
    );
  }
}
