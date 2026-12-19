import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosqscape_app/main.dart';
import 'package:mosqscape_app/models/traveller_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Full lists and categories stay inside map results', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp(profile: TravellerProfile()));
    await tester.pumpAndSettle();

    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.pumpAndSettle();
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    for (final label in ['Explore', 'Home', 'Mosque', 'Search']) {
      expect(find.text(label), findsNothing);
    }
    await tap(find.text('Explore map'));
    await tap(find.text('View all'));
    await tap(find.textContaining('View all (').first);
    expect(find.text('Masjid Kristal'), findsOneWidget);
    await tap(find.byTooltip('Back to results'));
    await tap(find.textContaining('View all (').last);
    expect(find.text('Taman Tamadun Islam'), findsOneWidget);
    await tap(find.byTooltip('Back to results'));
    final verticalScroll = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    for (final category in ['Food', 'Events']) {
      await tester.scrollUntilVisible(
        find.text(category),
        240,
        scrollable: verticalScroll.first,
      );
      await tap(find.text(category));
      expect(find.byTooltip('Refresh'), findsOneWidget);
      await tap(find.byTooltip('Back to results'));
    }
    await tap(find.text('Compact'));
    expect(find.text('Nearby mosque'), findsOneWidget);
  });

  testWidgets('Welcome guest onboarding opens Adaptive Home and Mosque details', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Continue as guest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip this question'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose a location'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kuala Terengganu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('guide\nis ready'), findsOneWidget);
    await tester.tap(find.text('Explore Kuala Terengganu'));
    await tester.pumpAndSettle();
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Terengganu'), findsOneWidget);
    await tester.tap(find.text('Explore map'));
    await tester.pumpAndSettle();
    expect(find.text('Nearby mosque'), findsOneWidget);
    expect(find.text('Masjid Kristal'), findsWidgets);
    await tester.tap(find.text('Masjid Kristal').first);
    await tester.pumpAndSettle();
    expect(find.text('Mosque details'), findsOneWidget);
    expect(find.text('Ask Mosqscape'), findsOneWidget);
    expect(find.text('Get directions'), findsOneWidget);
  });
}
