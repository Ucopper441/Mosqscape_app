import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/terengganu_data.dart';
import '../models/place_model.dart';

/// Supabase-backed destinations linked to mosque profiles.
class PlaceService {
  bool usingBundledPlaces = false;
  Future<List<PlaceModel>> fetchAllPlaces() => _fetch('place');

  Future<List<PlaceModel>> fetchAllFoods() => _fetch('food');

  Future<List<PlaceModel>> fetchAllEvents() => _fetch('event');

  Future<List<PlaceModel>> _fetch(String type) async {
    try {
      final data = await Supabase.instance.client
          .from('content_items')
          .select()
          .eq('content_type', type)
          .eq('is_published', true)
          .order('title')
          .timeout(const Duration(seconds: 5));
      final places = (data as List)
          .map(
            (item) => PlaceModel.fromContent(Map<String, dynamic>.from(item)),
          )
          .toList();
      if (type != 'place' || places.isNotEmpty) {
        if (type == 'place') usingBundledPlaces = false;
        return List.unmodifiable(places);
      }
    } catch (_) {
      if (type != 'place') return const [];
    }
    usingBundledPlaces = true;
    return List.unmodifiable(terengganuPlaces);
  }

  Future<List<PlaceModel>> fetchPlacesNearMosque(dynamic mosqueId) async {
    final allPlaces = await fetchAllPlaces();
    final matchingPlaces = allPlaces
        .where((place) => place.mosqueId == mosqueId.toString())
        .toList();
    return matchingPlaces;
  }
}
