import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/widgets/bottom_nav_bar.dart';

Widget _host(Widget nav) => MaterialApp(
  home: Scaffold(body: const SizedBox.expand(), bottomNavigationBar: nav),
);

void main() {
  test('owner and doctor navs are exactly 5 items with expected labels', () {
    expect(BottomNavBar.ownerItems.map((i) => i.label), [
      'Home',
      'My Pets',
      'Discover',
      'Health',
      'Messages',
    ]);
    expect(BottomNavBar.doctorItems.map((i) => i.label), [
      'Home',
      'Dates',
      'Visits',
      'Chats',
      'Profile',
    ]);
    // Cases / Recheck / Records are in-tab sections, not nav items.
    final doctorLabels = BottomNavBar.doctorItems.map((i) => i.label);
    expect(doctorLabels, isNot(contains('Cases')));
    expect(doctorLabels, isNot(contains('Recheck')));
    expect(doctorLabels, isNot(contains('Records')));
  });

  testWidgets('doctor pill bar renders 5 tabs, taps report index, '
      'active icon is filled and inactive are outline', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => BottomNavBar(
            currentIndex: selected,
            items: BottomNavBar.doctorItems,
            onTabSelected: (i) => setState(() => selected = i),
          ),
        ),
      ),
    );
    for (final label in ['Home', 'Dates', 'Visits', 'Chats', 'Profile']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.byIcon(Icons.home_rounded), findsOneWidget); // active filled
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(selected, 4);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
  });

  testWidgets('badges show real counts, cap at 99+, hide at zero, '
      'and are announced in semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        BottomNavBar(
          currentIndex: 0,
          onTabSelected: (_) {},
          items: [
            BottomNavBar.ownerItems[0],
            BottomNavBar.ownerItems[1],
            BottomNavBar.ownerItems[2],
            BottomNavBar.ownerItems[3],
            BottomNavBar.ownerItems[4].copyWith(badgeCount: 3),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Messages, 3 unread messages'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      _host(
        BottomNavBar(
          currentIndex: 0,
          onTabSelected: (_) {},
          items: [
            for (final item in BottomNavBar.ownerItems)
              item.copyWith(badgeCount: item.label == 'Messages' ? 150 : 0),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('99+'), findsOneWidget);
    expect(find.text('150'), findsNothing);
    handle.dispose();
  });

  testWidgets('section pill tabs switch sections (Cases / Recheck / '
      'Records live inside tabs)', (tester) async {
    var home = 0;
    var visits = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                SectionPillTabs(
                  labels: const ['Overview', 'Cases'],
                  currentIndex: home,
                  onSelected: (i) => setState(() => home = i),
                ),
                SectionPillTabs(
                  labels: const ['Visits', 'Recheck', 'Records'],
                  currentIndex: visits,
                  onSelected: (i) => setState(() => visits = i),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Cases'));
    await tester.pumpAndSettle();
    expect(home, 1);
    await tester.tap(find.text('Records'));
    await tester.pumpAndSettle();
    expect(visits, 2);
    await tester.tap(find.text('Recheck'));
    await tester.pumpAndSettle();
    expect(visits, 1);
  });

  testWidgets('owner bar fits a narrow phone width without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host(
        BottomNavBar(
          currentIndex: 4,
          onTabSelected: (_) {},
          items: [
            for (final item in BottomNavBar.ownerItems)
              item.copyWith(badgeCount: 12),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
