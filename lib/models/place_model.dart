import 'destination_model.dart';

class PlaceModel extends DestinationModel {
  const PlaceModel({
    required super.id,
    required super.name,
    this.mosqueId,
    this.category,
    super.description,
    super.imageUrl,
    super.city,
    super.latitude,
    super.longitude,
    super.rating,
  });

  /// Null means the temporary place is suitable for all mosque pages.
  final String? mosqueId;
  final String? category;
}
