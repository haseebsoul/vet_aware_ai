import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/widgets/bottom_nav_bar.dart';

void main() {
  testWidgets('Bottom navigation reports the selected section', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _NavigationHarness()));

    expect(find.text('Selected tab: 0'), findsOneWidget);

    final nav = find.byType(BottomNavBar);
    await tester.tap(
      find.descendant(of: nav, matching: find.byIcon(Icons.pets_outlined)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Selected tab: 1'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(BottomNavBar),
        matching: find.byIcon(Icons.medical_services_outlined),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Selected tab: 3'), findsOneWidget); // Health tab
  });
}

class _NavigationHarness extends StatefulWidget {
  const _NavigationHarness();

  @override
  State<_NavigationHarness> createState() => _NavigationHarnessState();
}

class _NavigationHarnessState extends State<_NavigationHarness> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('Selected tab: $_index')),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _index,
        onTabSelected: (value) => setState(() => _index = value),
      ),
    );
  }
}
