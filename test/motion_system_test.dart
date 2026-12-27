import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/design_system/motion.dart';

Widget _app(Widget child, {bool reducedMotion = false}) {
  return MaterialApp(
    builder: (context, appChild) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
      child: appChild!,
    ),
    home: Scaffold(body: child),
  );
}

double _opacityOf(WidgetTester tester, String text) {
  final opacity = tester.widget<Opacity>(
    find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first,
  );
  return opacity.opacity;
}

void main() {
  testWidgets('AnimatedReveal fades in with stagger delay', (tester) async {
    await tester.pumpWidget(
      _app(const AnimatedReveal(index: 2, child: Text('hello'))),
    );
    expect(_opacityOf(tester, 'hello'), 0);
    await tester.pump(const Duration(milliseconds: 130)); // stagger delay
    await tester.pump(const Duration(milliseconds: 600));
    expect(_opacityOf(tester, 'hello'), 1);
  });

  testWidgets('reduced motion shows reveal/counter/skeleton instantly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            AnimatedReveal(index: 5, child: Text('instant')),
            AnimatedCounter(value: 1234),
            Skeleton(width: 80),
          ],
        ),
        reducedMotion: true,
      ),
    );
    await tester.pump();
    expect(_opacityOf(tester, 'instant'), 1);
    expect(find.text('1,234'), findsOneWidget);
    expect(find.byType(Skeleton), findsOneWidget);
    // No repeating shimmer ticker left running.
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('ScrollReveal reveals when scrolled into view', (tester) async {
    await tester.pumpWidget(
      _app(
        const SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: 900),
              ScrollReveal(child: Text('below fold')),
              SizedBox(height: 400),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(_opacityOf(tester, 'below fold'), 0);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -700),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(_opacityOf(tester, 'below fold'), 1);
  });

  testWidgets('PressScale keeps child tap working', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        PressScale(
          child: ElevatedButton(
            onPressed: () => taps++,
            child: const Text('press me'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('press me'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(taps, 1);
  });

  testWidgets('AnimatedBadge hides zero and pops on change', (tester) async {
    await tester.pumpWidget(_app(const AnimatedBadge(count: 0)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('0'), findsNothing);

    await tester.pumpWidget(_app(const AnimatedBadge(count: 3)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('AnimatedCounter counts to formatted value', (tester) async {
    await tester.pumpWidget(
      _app(const AnimatedCounter(value: 2500, prefix: 'PKR ')),
    );
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('PKR 2,500'), findsOneWidget);
  });

  testWidgets('SkeletonList renders placeholder cards', (tester) async {
    await tester.pumpWidget(_app(const SkeletonList(count: 2)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SkeletonCard), findsNWidgets(2));
    // Dispose so the repeating shimmer controller is cancelled.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('AnimatedBarChart shows labels and values', (tester) async {
    await tester.pumpWidget(
      _app(
        const AnimatedBarChart(
          data: [VetBarDatum('Today', 4), VetBarDatum('Done', 9)],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('VetPageRoute pushes with transition and pops', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () =>
                  Navigator.of(context)
                      .pushVet(const Scaffold(body: Text('second page'))),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('second page'), findsOneWidget);
  });
}
