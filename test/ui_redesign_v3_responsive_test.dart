import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/data/dummy_pets.dart';
import 'package:vet_aware_ai/models/pet.dart';
import 'package:vet_aware_ai/screens/add_pet_screen.dart';
import 'package:vet_aware_ai/screens/main_shell.dart';
import 'package:vet_aware_ai/screens/home_screen.dart';
import 'package:vet_aware_ai/screens/my_pets_screen.dart';
import 'package:vet_aware_ai/screens/check_screen.dart';
import 'package:vet_aware_ai/screens/pet_care_awareness_screen.dart';
import 'package:vet_aware_ai/screens/profile_screen.dart';
import 'package:vet_aware_ai/screens/pet_detail_screen.dart';
import 'package:vet_aware_ai/screens/login_screen.dart';
import 'package:vet_aware_ai/screens/sign_up_screen.dart';
import 'package:vet_aware_ai/screens/welcome_screen.dart';
import 'package:vet_aware_ai/widgets/bottom_nav_bar.dart';

void main() {
  setUp(() {
    petCollection
      ..clear()
      ..addAll(dummyPets);
  });

  testWidgets(
    'FIELDNOTE screens fit a 360dp viewport at 1.3 text scale',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Future<void> pumpScreen(Widget screen) async {
        await tester.pumpWidget(
          MaterialApp(
            home: screen,
            routes: {
              '/home': (context) => const MainShell(),
              '/pets': (context) => const MainShell(initialIndex: 1),
              '/check': (context) => const MainShell(initialIndex: 2),
              '/learn': (context) => const MainShell(initialIndex: 3),
              '/profile': (context) => const MainShell(initialIndex: 4),
              '/pet-profile': (context) => PetProfileScreen(
                    pet: ModalRoute.of(context)!.settings.arguments
                        as Pet,
                  ),
            },
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  textScaler: TextScaler.linear(1.3),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        final exception = tester.takeException();
        if (exception != null) {
          debugPrint('Responsive failure in ${screen.runtimeType}: $exception');
          debugDumpRenderTree();
          fail('${screen.runtimeType} overflowed or clipped at 360dp / 1.3x text.');
        }
      }

      await pumpScreen(const WelcomeScreen());
      await pumpScreen(const LoginScreen());
      await pumpScreen(const SignUpScreen());

      // Check each tab in isolation so any 360dp overflow is attributed to
      // the screen that owns it before testing the combined MainShell.
      await pumpScreen(const HomeScreen());
      await pumpScreen(const MyPetsScreen());
      await pumpScreen(const CheckScreen());
      await pumpScreen(const PetCareAwarenessScreen());
      await pumpScreen(const ProfileScreen());

      await pumpScreen(
        Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: const BottomNavBar(activeIndex: 0),
        ),
      );
      await pumpScreen(const MainShell());
      final dock = find.byType(BottomNavBar);
      for (final icon in [
        Icons.pets_rounded,
        Icons.medical_services_rounded,
        Icons.menu_book_rounded,
        Icons.person_rounded,
        Icons.home_rounded,
      ]) {
        await tester.tap(
          find.descendant(of: dock, matching: find.byIcon(icon)),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'A main tab overflowed at 360dp / 1.3x text.',
        );
      }

      await pumpScreen(const AddPetScreen());
      await pumpScreen(PetProfileScreen(pet: dummyPets.first));
    },
  );
  testWidgets(
    'FIELDNOTE split layouts fit a wide viewport at 1.3 text scale',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1100, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final screens = <Widget>[
        const WelcomeScreen(),
        const LoginScreen(),
        const SignUpScreen(),
        const HomeScreen(),
        const MyPetsScreen(),
        const CheckScreen(),
        const PetCareAwarenessScreen(),
        const ProfileScreen(),
        const MainShell(),
        const AddPetScreen(),
        PetProfileScreen(pet: dummyPets.first),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(
          MaterialApp(
            home: screen,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  textScaler: TextScaler.linear(1.3),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: '${screen.runtimeType} overflowed at 1100dp / 1.3x text.',
        );
      }
    },
  );

  testWidgets(
    'FIELDNOTE breakpoint switches to the Trail Dock at 840dp / 1.3x text',
    (WidgetTester tester) async {
      final semantics = tester.ensureSemantics();
      addTearDown(semantics.dispose);
      tester.view.physicalSize = const Size(840, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: const MainShell(),
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(textScaler: TextScaler.linear(1.3)),
              child: child ?? const SizedBox.shrink(),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(TrailDock), findsOneWidget);
      expect(find.byType(BottomNavBar), findsNothing);

      final targets = find.descendant(
        of: find.byType(TrailDock),
        matching: find.byType(InkWell),
      );
      expect(targets, findsNWidgets(5));
      for (final target in tester.widgetList<InkWell>(targets)) {
        final size = tester.getSize(find.byWidget(target));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }

      final destinationLabels = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byType(TrailDock),
              matching: find.byType(Semantics),
            ),
          )
          .map((widget) => widget.properties.label)
          .toSet();
      for (final label in ['Home', 'Pets', 'Check', 'Learn', 'Profile']) {
        expect(destinationLabels, contains(label));
      }
    },
  );
}
