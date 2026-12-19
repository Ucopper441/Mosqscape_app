import 'package:latlong2/latlong.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import 'navigation_service.dart';

/// Shared by the guide, mosque details and directions.
class NearbyPlaces {
  static double? metres(MosqueModel mosque, PlaceModel place) {
    final start = NavigationService.point(mosque),
        end = NavigationService.point(place);
    if (start == null || end == null) return null;
    return const Distance()(start, end);
  }

  static bool _near(MosqueModel mosque, PlaceModel place) {
    if (mosque.id != null && place.mosqueId == mosque.id.toString()) {
      return true;
    }
    final distance = metres(mosque, place);
    return distance != null && distance <= 5000;
  }

  static bool isHalalListing(PlaceModel place) => const {
    'halal',
    'halal food',
    'halal restaurant',
    'makanan halal',
  }.contains(place.category?.trim().toLowerCase());

  static final _other = RegExp(
    r'\b(mosques?|masjid|halal|food|restaurants?|dining|eat|caf[eé]|lunch|dinner|breakfast|makan|makanan|restoran|sarapan)\b',
    caseSensitive: false,
  );

  static List<PlaceModel> attractions(
    MosqueModel mosque,
    Iterable<PlaceModel> places,
  ) => places
      .where((p) => !_other.hasMatch(p.category ?? '') && _near(mosque, p))
      .toList();

  static List<PlaceModel> halal(
    MosqueModel mosque,
    Iterable<PlaceModel> places,
  ) => {
    for (final p in places)
      if (isHalalListing(p) && _near(mosque, p)) p.id: p,
  }.values.toList();
}
