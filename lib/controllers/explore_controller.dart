import 'package:flutter/foundation.dart';

import '../models/destination_model.dart';
import '../models/mosque_model.dart';
import '../models/place_model.dart';
import '../services/mosque_service.dart';
import '../services/place_service.dart';

enum ExploreCategory { places, events, mosques, foods }

/// Coordinates explore categories and data without coupling them to the UI.
class ExploreController extends ChangeNotifier {
  ExploreController({
    MosqueService? mosqueService,
    PlaceService? placeService,
  })  : _mosqueService = mosqueService ?? MosqueService(),
        _placeService = placeService ?? PlaceService();

  final MosqueService _mosqueService;
  final PlaceService _placeService;

  List<MosqueModel> _mosques = [];
  List<PlaceModel> _places = [];
  ExploreCategory _category = ExploreCategory.mosques;
  bool _isLoading = false;

  ExploreCategory get category => _category;
  bool get isLoading => _isLoading;
  List<DestinationModel> get destinations {
    final items = switch (_category) {
      ExploreCategory.mosques => _mosques,
      ExploreCategory.places => _places,
      ExploreCategory.events => <DestinationModel>[],
      ExploreCategory.foods => _places
          .where((place) => place.category?.toLowerCase() == 'food')
          .toList(),
    };
    return List.unmodifiable(items);
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    _mosques = await _mosqueService.fetchAllMosques();
    _places = await _placeService.fetchAllPlaces();
    _isLoading = false;
    notifyListeners();
  }

  void selectCategory(ExploreCategory value) {
    _category = value;
    notifyListeners();
  }
}
