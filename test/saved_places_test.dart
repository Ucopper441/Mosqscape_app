import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mosqscape_app/main.dart';
import 'package:mosqscape_app/controllers/saved_places.dart';
import 'package:mosqscape_app/models/mosque_model.dart';
import 'package:mosqscape_app/models/place_model.dart';
import 'package:mosqscape_app/models/traveller_profile.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'Same ID across categories keeps two distinct offline snapshots',
    () async {
      final store = SavedPlaces();
      await store.load();
      final mosque = MosqueModel(
        id: 1,
        name: 'Mosque',
        imageUrls: ['photo.jpg'],
        architecture: 'Timber',
        distanceMeters: 52,
      );
      const place = PlaceModel(
        id: 1,
        name: 'Beach',
        category: 'Beach',
        mosqueId: '1',
        latitude: 4.0,
      );
      expect(await store.setSaved(mosque, true), isTrue);
      await store.setSaved(mosque, true);
      await store.setSaved(place, true);
      store.dispose();
      final restored = SavedPlaces();
      await restored.load();
      expect(restored.items.length, 2);
      final m = restored.items.whereType<MosqueModel>().single;
      expect(m.imageUrls, ['photo.jpg']);
      expect(m.architecture, 'Timber');
      expect(m.distanceMeters, isNull);
      expect(restored.items.whereType<PlaceModel>().single.mosqueId, '1');
      await restored.setSaved(mosque, false);
      expect(restored.contains(place), isTrue);
      expect(restored.contains(mosque), isFalse);
      restored.dispose();
    },
  );

  testWidgets(
    'Save both types, restart, filter, reopen and undo removal from profile',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      const app = MyApp(profile: TravellerProfile(name: 'Aina'));
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      await tap(find.text('Explore map'));
      await tap(find.text('View all'));
      await tap(find.text('Masjid Kristal'));
      await tap(find.text('Save'));
      expect(find.text('Saved'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Taman Tamadun Islam'),
        260,
        scrollable: find.byType(Scrollable).first,
      );
      await tap(find.text('Taman Tamadun Islam'));
      await tap(find.text('Save'));
      expect(find.text('Saved'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      await tap(find.byTooltip('My profile'));
      expect(find.text('1 mosque · 1 attraction'), findsOneWidget);
      await tap(find.text('Saved places'));
      await tap(find.byTooltip('Directions to Masjid Kristal'));
      expect(find.text('Open Google Maps'), findsOneWidget);
      await tap(find.byTooltip('Back'));
      expect(
        tester.getTopLeft(find.text('Masjid Kristal')).dy,
        lessThan(tester.getTopLeft(find.text('Taman Tamadun Islam')).dy),
      );
      await tap(find.text('Mosques'));
      expect(find.text('Taman Tamadun Islam'), findsNothing);
      await tap(find.text('Attractions'));
      expect(find.text('Masjid Kristal'), findsNothing);
      await tap(find.text('Taman Tamadun Islam'));
      expect(find.text('Saved'), findsOneWidget);
      await tap(find.byTooltip('Back'));
      await tap(find.byTooltip('Remove from saved places'));
      expect(find.text('No saved attractions yet'), findsOneWidget);
      await tap(find.text('Undo'));
      expect(find.text('Taman Tamadun Islam'), findsOneWidget);
    },
  );
}
