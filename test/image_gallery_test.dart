import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vet_aware_ai/widgets/image_gallery.dart';
import 'package:vet_aware_ai/screens/store_screen.dart';

void main() {
  test('gallery has all categories from bundled assets', () {
    final items = buildGalleryItems();
    for (final c in galleryCategories.skip(1)) {
      expect(items.where((i) => i.category == c), isNotEmpty, reason: c);
    }
    expect(items.every((i) => i.imagePath.startsWith('assets/')), isTrue);
  });

  testWidgets('category filter works', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: ImageGallery())),
      ),
    );
    expect(find.text('Pet gallery'), findsNothing);
    expect(find.text('Dogs'), findsWidgets);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Cats'));
    await tester.pump();
    expect(find.text('Cats'), findsWidgets);
  });

  testWidgets('gallery screenshot', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pet gallery',
                    style:
                        TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                SizedBox(height: 12),
                ImageGallery(initialCount: 6),
              ],
            ),
          ),
        ),
      ),
    ));
    await tester.runAsync(() async {
      for (final item in buildGalleryItems().take(6)) {
        await precacheImage(AssetImage(item.imagePath),
            tester.element(find.byType(ImageGallery)));
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump();
    await expectLater(find.byType(ImageGallery),
        matchesGoldenFile('../docs/ui-review/gallery/pet_gallery.png'));
  });

  testWidgets('store sort popup opens', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StoreScreen()));
    await tester.pump();
    expect(find.text('Browse photos'), findsOneWidget);
    await tester.ensureVisible(find.text('Featured'));
    await tester.tap(find.text('Featured'));
    await tester.pumpAndSettle();
    expect(find.text('Price: low to high'), findsWidgets);
  });
}
