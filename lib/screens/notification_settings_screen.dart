import 'package:material_ui/material_ui.dart';

import '../services/app_preferences.dart';
import '../services/notification_service.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

/// Notification settings: master toggle, per-category mute, quiet
/// hours, sound profile and volume. Applies to both roles; persisted
/// per account on this device.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  @override
  void initState() {
    super.initState();
    NotificationService.instance.ensureLoaded();
  }

  Future<void> _pickHour({required bool start}) async {
    final quiet = NotificationService.instance.quietHours.value;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: start ? quiet.startHour : quiet.endHour,
        minute: start ? quiet.startMinute : quiet.endMinute,
      ),
    );
    if (picked == null) return;
    await NotificationService.instance.setQuietHours(
      QuietHours(
        enabled: quiet.enabled,
        startHour: start ? picked.hour : quiet.startHour,
        startMinute: start ? picked.minute : quiet.startMinute,
        endHour: start ? quiet.endHour : picked.hour,
        endMinute: start ? quiet.endMinute : picked.minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = NotificationService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Notification settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.screenPadding,
            8,
            AppTheme.screenPadding,
            32,
          ),
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: AppPreferences.notificationsEnabled,
              builder: (context, enabled, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Notifications',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                subtitle: const Text(
                  'Sounds and alerts for messages, reports and more.',
                ),
                value: enabled,
                onChanged: AppPreferences.setNotifications,
              ),
            ),
            const SizedBox(height: 18),
            Text('Categories', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Muted categories still arrive in your inbox, silently.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            ValueListenableBuilder<Set<NotificationCategory>>(
              valueListenable: service.mutedCategories,
              builder: (context, muted, _) => Card(
                child: Column(
                  children: [
                    for (final category in NotificationCategory.values) ...[
                      SwitchListTile(
                        title: Text(
                          category.label,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(category.description),
                        value: !muted.contains(category),
                        onChanged: (on) =>
                            service.setCategoryMuted(category, !on),
                      ),
                      if (category != NotificationCategory.values.last)
                        const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text('Quiet hours', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'No sounds during quiet hours; notifications still arrive.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 10),
            ValueListenableBuilder<QuietHours>(
              valueListenable: service.quietHours,
              builder: (context, quiet, _) => Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text(
                        'Enable quiet hours',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(quiet.label),
                      value: quiet.enabled,
                      onChanged: (on) => service.setQuietHours(
                        QuietHours(
                          enabled: on,
                          startHour: quiet.startHour,
                          startMinute: quiet.startMinute,
                          endHour: quiet.endHour,
                          endMinute: quiet.endMinute,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Starts'),
                      trailing: Text(quiet.startLabel),
                      onTap: () => _pickHour(start: true),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      title: const Text('Ends'),
                      trailing: Text(quiet.endLabel),
                      onTap: () => _pickHour(start: false),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text('Sound', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            ValueListenableBuilder<SoundProfile>(
              valueListenable: AppPreferences.soundProfile,
              builder: (context, current, _) => Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final profile in SoundProfile.values)
                    ChoiceChip(
                      label: Text(profile.label),
                      selected: profile == current,
                      onSelected: (_) async {
                        await AppPreferences.setSoundProfile(profile);
                        await SoundService.play(SoundEvent.pop);
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<double>(
              valueListenable: AppPreferences.soundVolume,
              builder: (context, volume, _) => Row(
                children: [
                  const Icon(Icons.volume_down_rounded),
                  Expanded(
                    child: Slider(
                      value: volume,
                      onChanged: AppPreferences.setSoundVolume,
                      onChangeEnd: (_) => SoundService.tap(),
                    ),
                  ),
                  const Icon(Icons.volume_up_rounded),
                  const SizedBox(width: 8),
                  Text('${(volume * 100).round()}%'),
                ],
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: AppPreferences.soundMuted,
              builder: (context, muted, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Mute all sounds',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                value: muted,
                onChanged: AppPreferences.setSoundMuted,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () =>
                  Navigator.of(context).pushNamed('/sound-settings'),
              icon: const Icon(Icons.tune_rounded),
              label: const Text('More sound & haptics options'),
            ),
          ],
        ),
      ),
    );
  }
}
