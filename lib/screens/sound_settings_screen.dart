import 'package:flutter/material.dart';

import '../services/app_preferences.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

/// Sound profile, mute, volume and haptics settings. Persisted per
/// account via [AppPreferences]; every change previews itself.
class SoundSettingsScreen extends StatelessWidget {
  const SoundSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sound & haptics')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.screenPadding,
            8,
            AppTheme.screenPadding,
            32,
          ),
          children: [
            Text(
              'How VetAware sounds',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Pick a profile, then fine-tune volume and vibration. '
              'Settings are saved for your account on this device.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 22),
            Text('Profile', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            ValueListenableBuilder<SoundProfile>(
              valueListenable: AppPreferences.soundProfile,
              builder: (context, current, _) => Column(
                children: [
                  for (final profile in SoundProfile.values)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: RadioListTile<SoundProfile>(
                        value: profile,
                        groupValue: current,
                        onChanged: (value) async {
                          if (value == null) return;
                          await AppPreferences.setSoundProfile(value);
                          await SoundService.play(SoundEvent.pop);
                        },
                        title: Text(
                          profile.label,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(profile.description),
                        secondary: Icon(switch (profile) {
                          SoundProfile.soft => Icons.volume_down_rounded,
                          SoundProfile.playful => Icons.music_note_rounded,
                          SoundProfile.minimal => Icons.remove_circle_outline,
                          SoundProfile.silent => Icons.volume_off_rounded,
                        }, color: context.palette.primary),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Volume', style: Theme.of(context).textTheme.titleLarge),
            ValueListenableBuilder<bool>(
              valueListenable: AppPreferences.soundMuted,
              builder: (context, muted, _) => Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Mute sounds',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text('Haptics can stay on separately.'),
                    value: muted,
                    onChanged: (value) async {
                      await AppPreferences.setSoundMuted(value);
                      if (!value) await SoundService.tap();
                    },
                  ),
                  ValueListenableBuilder<double>(
                    valueListenable: AppPreferences.soundVolume,
                    builder: (context, volume, _) => Row(
                      children: [
                        Icon(
                          Icons.volume_down_rounded,
                          color: context.palette.muted,
                        ),
                        Expanded(
                          child: Slider(
                            value: volume,
                            onChanged: muted
                                ? null
                                : (value) =>
                                      AppPreferences.setSoundVolume(value),
                            onChangeEnd: (_) => SoundService.tap(),
                          ),
                        ),
                        Icon(
                          Icons.volume_up_rounded,
                          color: context.palette.muted,
                        ),
                        const SizedBox(width: 8),
                        Text('${(volume * 100).round()}%'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<bool>(
              valueListenable: AppPreferences.hapticsEnabled,
              builder: (context, enabled, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Haptic feedback',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Gentle vibration on taps and outcomes.'),
                value: enabled,
                onChanged: (value) async {
                  await AppPreferences.setHaptics(value);
                  if (value) await SoundService.tap();
                },
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => SoundService.success(),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Test sound'),
            ),
          ],
        ),
      ),
    );
  }
}
