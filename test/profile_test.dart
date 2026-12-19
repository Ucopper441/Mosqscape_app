import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mosqscape_app/main.dart';
import 'package:mosqscape_app/models/traveller_profile.dart';
import 'package:mosqscape_app/models/place_model.dart';
import 'package:mosqscape_app/models/mosque_model.dart';
import 'package:mosqscape_app/screens/home_screen.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Age suggests a view but never overrides an explicit choice', () {
    expect(const TravellerProfile().effective, DisplayMode.standard);
    expect(
      const TravellerProfile(age: AgeGroup.youngAdult).effective,
      DisplayMode.explore,
    );
    expect(
      const TravellerProfile(age: AgeGroup.senior).effective,
      DisplayMode.comfort,
    );
    expect(
      const TravellerProfile(
        age: AgeGroup.senior,
        mode: DisplayMode.standard,
      ).effective,
      DisplayMode.standard,
    );
  });
  test(
    'Personalization ranks each category stably and retains other listings',
    () {
      const p = TravellerProfile(interests: {Interest.coast});
      expect(
        p
            .ranked([
              MosqueModel(id: 1, name: 'A'),
              MosqueModel(id: 2, name: 'Masjid Terapung'),
            ])
            .first
            .id,
        2,
      );
      expect(
        p
            .ranked(const [
              PlaceModel(id: 1, name: 'A'),
              PlaceModel(id: 2, name: 'B', category: 'Beach'),
              PlaceModel(id: 3, name: 'C'),
            ])
            .map((e) => e.id),
        [2, 1, 3],
      );
    },
  );
  testWidgets('Complete onboarding, change profile and restore the saved map', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> tap(String title) async {
      final target = find.text(title).first;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const MyApp());
    await tap('Start exploring');
    await tester.enterText(find.byType(TextField), 'Aina');
    await tap('18–29');
    await tap('Continue');
    await tap('Waterfront');
    await tap('Continue');
    expect(find.textContaining('Currently Explorer'), findsOneWidget);
    await tap('Open my map');
    expect(find.text('A'), findsOneWidget);
    expect(find.text('Waterfront'), findsOneWidget);
    await tester.tap(find.byTooltip('My profile'));
    await tester.pumpAndSettle();
    await tap('60+');
    await tap('Nature');
    await tester.scrollUntilVisible(
      find.text('Comfort'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tap('Comfort');
    await tap('Save changes');
    expect(find.text('Waterfront'), findsNothing);
    final profile = await TravellerProfile.load();
    expect(profile?.name, 'Aina');
    expect(profile?.age, AgeGroup.senior);
    expect(profile?.interests, {Interest.coast, Interest.outdoors});
    expect(profile?.mode, DisplayMode.comfort);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(MyApp(profile: profile));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Start exploring'), findsNothing);
    await tap('View results');
    expect(find.text('Mosques'), findsOneWidget);
  });
}
