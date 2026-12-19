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
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    for (final label in ['Explore', 'Home', 'Mosque', 'Search']) {
      expect(find.text(label), findsNothing);
    }
    await tap(find.text('View results'));
    await tap(find.textContaining('View all (').first);
    expect(find.text('Masjid Kristal'), findsOneWidget);
    expect(find.byTooltip('My profile'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(find.textContaining('View all (').last);
    expect(find.text('Taman Tamadun Islam'), findsOneWidget);
    await tap(find.byTooltip('Back to results'));
    for (final category in ['Food', 'Events']) {
      await tap(find.text(category));
      expect(find.byTooltip('Refresh'), findsOneWidget);
      await tap(find.byTooltip('Back to results'));
    }
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('View results'), findsOneWidget);
  });
  testWidgets('Enter opens Home with mosques before attractions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Start exploring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Find nearby mosques'), findsOneWidget);
    await tester.tap(find.text('View results'));
    await tester.pumpAndSettle();
    expect(find.textContaining('built-in Terengganu'), findsOneWidget);
    expect(find.text('Masjid Kristal'), findsOneWidget);
    final mosque = tester.getTopLeft(find.text('Mosques').first);
    final place = tester.getTopLeft(find.text('Attractions').first);
    expect(mosque.dy, lessThan(place.dy));
    await tester.enterText(find.byType(TextField).first, 'kristal');
    await tester.pumpAndSettle();
    expect(find.text('No attractions found.'), findsOneWidget);
    await tester.tap(find.text('Masjid Kristal'));
    await tester.pumpAndSettle();
    expect(find.text('Mosque details'), findsOneWidget);
    expect(find.text('Places To Go Near the Mosque'), findsOneWidget);
    expect(find.text('Taman Tamadun Islam'), findsOneWidget);
  });
}
