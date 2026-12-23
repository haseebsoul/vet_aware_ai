import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/widgets/statistics_panel.dart';

void main() {
  testWidgets('panel counts real events and range switch re-windows', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatisticsPanel(
              activityLabel: 'Appointment activity',
              categoryTitle: "Today's Practice by Category",
              nowOverride: DateTime(2026, 12, 23), // Wednesday
              categories: const [
                StatisticCategory('Requested', StatisticsPanel.lavender),
                StatisticCategory('Confirmed', StatisticsPanel.mint),
                StatisticCategory('Completed', StatisticsPanel.blue),
                StatisticCategory('Cancelled', StatisticsPanel.yellow),
              ],
              events: [
                StatisticEvent(DateTime(2026, 12, 23), 'Requested'),
                StatisticEvent(DateTime(2026, 12, 23), 'Confirmed'),
                StatisticEvent(DateTime(2026, 12, 21), 'Completed'),
                StatisticEvent(DateTime(2026, 11, 1), 'Completed'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Week'), findsOneWidget);
    expect(find.text('Month'), findsOneWidget);
    expect(find.text('Year'), findsOneWidget);
    expect(find.text('3 records'), findsOneWidget); // November excluded
    expect(find.text('1 · 33%'), findsNWidgets(3));
    await tester.tap(find.text('Year'));
    await tester.pumpAndSettle();
    expect(find.text('4 records'), findsOneWidget);
  });
}
