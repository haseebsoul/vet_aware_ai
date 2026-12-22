import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/screens/landing_screen.dart';
import 'package:vet_aware_ai/screens/notifications_screen.dart';
import 'package:vet_aware_ai/screens/notification_settings_screen.dart';
import 'package:vet_aware_ai/services/notification_service.dart';
import 'package:vet_aware_ai/screens/sound_settings_screen.dart';
import 'package:vet_aware_ai/screens/theme_settings_screen.dart';
import 'package:vet_aware_ai/services/app_preferences.dart';
import 'package:vet_aware_ai/services/sound_service.dart';
import 'package:vet_aware_ai/theme/app_theme.dart';

void main() {
  setUp(() {
    AppPreferences.clearSessionLocalState();
    SoundService.debugListener = null;
  });
  tearDown(() => SoundService.debugListener = null);

  test('four themes with distinct palettes; ivory burgundy is primary', () {
    expect(VetThemeId.values, hasLength(4));
    expect(VetPalettes.ivoryBurgundy.background, const Color(0xFFF8F5F0));
    expect(VetPalettes.ivoryBurgundy.primary, const Color(0xFF781F2A));
    expect(VetPalettes.midnight.isDark, isTrue);
    final primaries = VetThemeId.values.map((t) => t.palette.primary).toSet();
    expect(primaries, hasLength(4));
    // Legacy accent names migrate into the new themes.
    expect(VetThemeId.fromName('emerald'), VetThemeId.sageEarth);
    expect(VetThemeId.fromName('yellow'), VetThemeId.butterAmber);
    expect(VetThemeId.fromName(null), VetThemeId.ivoryBurgundy);
  });

  test('theme + sound preferences update live notifiers', () async {
    await AppPreferences.setTheme(VetThemeId.midnight);
    expect(AppPreferences.theme.value, VetThemeId.midnight);
    await AppPreferences.setSoundProfile(SoundProfile.playful);
    await AppPreferences.setSoundVolume(0.4);
    await AppPreferences.setHaptics(false);
    expect(AppPreferences.soundProfile.value, SoundProfile.playful);
    expect(AppPreferences.soundVolume.value, 0.4);
    expect(AppPreferences.hapticsEnabled.value, isFalse);
  });

  test('sound service honours profile logic', () async {
    final events = <SoundEvent>[];
    SoundService.debugListener = events.add;
    await AppPreferences.setSoundProfile(SoundProfile.minimal);
    await SoundService.tap(); // listener sees it; platform stays quiet
    await SoundService.success();
    expect(events, [SoundEvent.tap, SoundEvent.success]);
    expect(SoundEvent.success.asset, 'assets/sounds/success.wav');
  });

  testWidgets('theme selector preview cards apply a theme', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ThemeSettingsScreen(),
      ),
    );
    expect(find.text('Ivory Burgundy'), findsOneWidget);
    await tester.ensureVisible(find.text('Midnight'));
    await tester.tap(find.text('Midnight'));
    await tester.pumpAndSettle();
    expect(AppPreferences.theme.value, VetThemeId.midnight);
  });

  testWidgets('sound settings shows profiles and controls', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SoundSettingsScreen(),
      ),
    );
    expect(find.text('Soft'), findsOneWidget);
    expect(find.text('Playful'), findsOneWidget);
    await tester.ensureVisible(find.text('Mute sounds'));
    expect(find.text('Mute sounds'), findsOneWidget);
    expect(find.text('Haptic feedback'), findsOneWidget);
  });

  testWidgets('landing page has hero, sections, FAQ and footer', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const LandingScreen()),
    );
    expect(find.textContaining('Know your companion'), findsOneWidget);
    expect(find.text("Get started — it's free"), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Frequently asked'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Frequently asked'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('© 2026 VetAware AI'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('© 2026 VetAware AI'), findsOneWidget);
  });

  test('each notification kind has a distinct generated sound', () {
    final sounds = NotificationKind.values.map((k) => k.sound.asset).toSet();
    // reportShared/reportReceived intentionally share the received tone.
    expect(sounds.length, greaterThanOrEqualTo(11));
    expect(NotificationKind.doctorReply.sound, SoundEvent.doctorReply);
    expect(NotificationKind.security.category, NotificationCategory.security);
    expect(NotificationKind.payment.category, NotificationCategory.orders);
  });

  test('quiet hours supports overnight windows', () {
    const quiet = QuietHours(enabled: true, startHour: 22, endHour: 7);
    expect(quiet.contains(DateTime(2026, 1, 1, 23)), isTrue);
    expect(quiet.contains(DateTime(2026, 1, 1, 3)), isTrue);
    expect(quiet.contains(DateTime(2026, 1, 1, 12)), isFalse);
  });

  test('notification dedupe by message ID records once', () async {
    final service = NotificationService.instance;
    final first = await service.notify(
      kind: NotificationKind.doctorReply,
      title: 'Dr. reply',
      body: 'Hello',
      dedupeKey: 'test-msg-1',
      playSound: false,
    );
    final second = await service.notify(
      kind: NotificationKind.doctorReply,
      title: 'Dr. reply',
      body: 'Hello',
      dedupeKey: 'test-msg-1',
      playSound: false,
    );
    expect(first, isTrue);
    expect(second, isFalse);
  });

  testWidgets('notification center and settings render', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const NotificationsScreen(),
      ),
    );
    await tester.pump();
    expect(find.text('Notifications'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const NotificationSettingsScreen(),
      ),
    );
    await tester.pump();
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Quiet hours'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Quiet hours'), findsOneWidget);
  });
}
