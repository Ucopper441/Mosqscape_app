import '../models/place_model.dart';
import '../data/terengganu_data.dart';

/// Built-in tourist destinations linked to each mosque profile.
class PlaceService {
  Future<List<PlaceModel>> fetchAllPlaces() async =>
      List.unmodifiable(terengganuPlaces);

  Future<List<PlaceModel>> fetchPlacesNearMosque(dynamic mosqueId) async {
    final matchingPlaces = terengganuPlaces
        .where((place) => place.mosqueId == mosqueId.toString())
        .toList();
    return matchingPlaces;
  }
}
