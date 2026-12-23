import 'package:material_ui/material_ui.dart';

import '../design_system/design_system.dart';
import '../services/app_preferences.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

/// Theme selector with live theme cards. Tapping a card applies and
/// persists the theme for the signed-in account on this device.
class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: SafeArea(
        child: ValueListenableBuilder<VetThemeId>(
          valueListenable: AppPreferences.theme,
          builder: (context, current, _) => ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.screenPadding,
              8,
              AppTheme.screenPadding,
              32,
            ),
            children: [
              Text(
                'Choose a theme',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Try each theme below. Your choice is saved for your '
                'account on this device.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoUp = constraints.maxWidth > 560;
                  final cards = [
                    for (final id in VetThemeId.values)
                      ThemePreviewCard(
                        palette: id.palette,
                        selected: id == current,
                        onTap: () async {
                          await AppPreferences.setTheme(id);
                          await SoundService.play(SoundEvent.pop);
                        },
                      ),
                  ];
                  if (!twoUp) {
                    return Column(
                      children: [
                        for (final card in cards) ...[
                          card,
                          const SizedBox(height: 16),
                        ],
                      ],
                    );
                  }
                  return GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 1.05,
                    children: cards,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
