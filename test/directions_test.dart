import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosqscape_app/controllers/saved_places.dart';
import 'package:mosqscape_app/models/mosque_model.dart';
import 'package:mosqscape_app/models/place_model.dart';
import 'package:mosqscape_app/screens/directions_screen.dart';
import 'package:mosqscape_app/screens/mosque_detail_screen.dart';
import 'package:mosqscape_app/services/navigation_service.dart';
import 'package:mosqscape_app/services/nearby_places.dart';
import 'package:mosqscape_app/data/terengganu_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final mosque = MosqueModel(
    id: 'm',
    name: 'Test Mosque',
    city: 'Kuala Lumpur',
    latitude: 3.14,
    longitude: 101.7,
  );
  const park = PlaceModel(
    id: 'p',
    name: 'Lake & Park',
    city: 'Kuala Lumpur',
    mosqueId: 'm',
  );
  const cafe = PlaceModel(
    id: 'f',
    name: 'Cafe',
    category: 'Halal food',
    latitude: 3.141,
    longitude: 101.7,
  );
  const other = PlaceModel(
    id: 'n',
    name: 'Unknown cafe',
    category: 'Food',
    mosqueId: 'm',
  );

  test(
    'Uses selected travel mode, coordinates, or a locality-qualified name',
    () {
      for (final mode in TravelMode.values) {
        final url = NavigationService.directions(mosque, mode);
        expect(url.host, 'www.google.com');
        expect(url.path, '/maps/dir/');
        expect(url.queryParameters['destination'], '3.14,101.7');
        expect(url.queryParameters['travelmode'], mode.name);
        expect(url.queryParameters.containsKey('origin'), isFalse);
      }
      final onward = NavigationService.directions(
        park,
        TravelMode.walking,
        origin: mosque,
      );
      expect(onward.queryParameters['origin'], '3.14,101.7');
      expect(
        onward.queryParameters['destination'],
        'Lake & Park, Kuala Lumpur, Malaysia',
      );
      expect(NavigationService.waze(park), isNull);
      expect(
        NavigationService.waze(mosque)?.queryParameters['ll'],
        '3.14,101.7',
      );
    },
  );

  test('Separates linked attractions from explicitly labeled halal food', () {
    const far = PlaceModel(
      id: 'far',
      name: 'Far away',
      category: 'Halal',
      latitude: 4.0,
      longitude: 101.7,
    );
    const items = [park, cafe, other, far];
    expect(NearbyPlaces.attractions(mosque, items), [park]);
    expect(NearbyPlaces.halal(mosque, items), [cafe]);
  });

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('Mosque details to directions, nearby attraction and back', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = SavedPlaces()..load();
    addTearDown(store.dispose);
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      SavedScope(
        store: store,
        child: MaterialApp(
          home: MosqueDetailScreen(mosque: terengganuMosques.first),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Get directions'));
    expect(find.text('Masjid Kristal'), findsOneWidget);
    expect(find.text('Waze'), findsOneWidget);
    await tap(tester, find.text('Walk'));
    expect(find.text('Waze'), findsNothing);
    await tap(tester, find.text('Transit'));
    expect(find.text('Open Google Maps'), findsOneWidget);
    await tap(tester, find.byTooltip('Directions to Taman Tamadun Islam'));
    expect(find.text('Masjid Kristal'), findsOneWidget);
    expect(find.text('Taman Tamadun Islam'), findsOneWidget);
    await tap(tester, find.text('Use my location'));
    expect(find.text('Your location'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Halal food'));
    expect(find.text('Search for halal food on Maps'), findsOneWidget);
    expect(find.textContaining('No nearby listings'), findsOneWidget);
  });

  testWidgets('Provider failure offers a copyable directions link', (
    tester,
  ) async {
    Uri? link;
    await tester.pumpWidget(
      MaterialApp(
        home: DirectionsScreen(
          destination: park,
          launch: (value) async {
            link = value;
            return false;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Walk'));
    await tap(tester, find.text('Open Google Maps'));
    expect(link?.queryParameters['travelmode'], 'walking');
    expect(link?.queryParameters['destination'], contains('Lake & Park'));
    expect(find.text('Copy link'), findsOneWidget);
  });

  testWidgets('Food directions start at the selected mosque', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: DirectionsScreen(
          destination: mosque,
          catalogue: Future.value([park]),
          foods: Future.value([cafe, other]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Halal food'));
    expect(find.text('Unknown cafe'), findsNothing);
    await tap(tester, find.byTooltip('Directions to Cafe'));
    expect(find.text('Test Mosque'), findsOneWidget);
    expect(find.text('Cafe'), findsOneWidget);
    expect(find.text('Waze'), findsNothing);
    await tap(tester, find.text('Use my location'));
    expect(find.text('Waze'), findsOneWidget);
  });
}
