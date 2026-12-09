import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../models/settings_models.dart';
import '../providers/settings_provider.dart';

(String, IconTone) _topicStyle(NotificationTopic t) => switch (t) {
      NotificationTopic.assignments => (AppIcons.tasks, IconTone.green),
      NotificationTopic.upcoming => (AppIcons.calendar, IconTone.blue),
      NotificationTopic.status => (AppIcons.activity, IconTone.amber),
      NotificationTopic.payments => (AppIcons.cash, IconTone.purple),
      NotificationTopic.business => (AppIcons.cloud, IconTone.grey),
    };

class NotificationPrefsScreen extends StatelessWidget {
  const NotificationPrefsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsProvider>();
    return AppScaffold(
      appBar: const WhiteAppBar(title: 'Notification preferences', backFallback: Routes.more),
      children: [
        if (s.isLoading)
          const SkeletonRows(count: 5)
        else if (s.hasError)
          ErrorState(onRetry: s.load)
        else ...[
          const Padding(padding: EdgeInsets.symmetric(horizontal: 2), child: CapsLabel('Tell me about')),
          ListCard(children: [
            for (final t in NotificationTopic.values)
              ListRow(
                leading: IconBox(_topicStyle(t).$1, tone: _topicStyle(t).$2),
                title: '',
                titleWidget: Text(t.title, style: AppText.bodyBold),
                subtitle: t.subtitle,
                trailing: AppSwitch(value: s.prefs.topics.contains(t), semanticLabel: t.title, onChanged: (v) => s.setTopic(t, v)),
              ),
          ]),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 2), child: CapsLabel('How')),
          ListCard(children: [
            ListRow(
              leading: const IconBox(AppIcons.bell, tone: IconTone.grey),
              title: 'Phone alerts',
              trailing: AppSwitch(value: s.prefs.phoneAlerts, semanticLabel: 'Phone alerts', onChanged: s.setPhoneAlerts),
            ),
            ListRow(
              leading: const IconBox(AppIcons.phone, tone: IconTone.grey),
              title: 'SMS for urgent items',
              trailing: AppSwitch(value: s.prefs.smsUrgent, semanticLabel: 'SMS', onChanged: s.setSmsUrgent),
            ),
            ListRow(
              leading: const IconBox(AppIcons.clock, tone: IconTone.grey),
              title: 'Quiet hours',
              subtitle: '10:00 PM to 4:00 AM',
              trailing: AppSwitch(value: s.prefs.quietHours, semanticLabel: 'Quiet hours', onChanged: s.setQuietHours),
            ),
          ]),
        ],
      ],
    );
  }
}
