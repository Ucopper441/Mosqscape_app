import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/place_model.dart';

/// Supabase-backed destinations linked to mosque profiles.
class PlaceService {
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
          .order('title');
      final places = (data as List)
          .map((item) => PlaceModel.fromContent(Map<String, dynamic>.from(item)))
          .toList();
      return List.unmodifiable(places);
    } catch (_) {
      return const [];
    }
  }

  Future<List<PlaceModel>> fetchPlacesNearMosque(dynamic mosqueId) async {
    final allPlaces = await fetchAllPlaces();
    final matchingPlaces = allPlaces
        .where((place) => place.mosqueId == mosqueId.toString())
        .toList();
    return matchingPlaces;
  }
}
