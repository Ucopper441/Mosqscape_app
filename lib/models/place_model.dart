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
    super.state,
    super.distanceMeters,
    super.latitude,
    super.longitude,
    super.rating,
  });

  /// Null means the temporary place is suitable for all mosque pages.
  final String? mosqueId;
  final String? category;

  factory PlaceModel.fromContent(Map<String, dynamic> json) {
    final details = Map<String, dynamic>.from(json['extra_details'] as Map? ?? const {});
    return PlaceModel(
      id: json['id'],
      name: json['title'] ?? 'Unknown place',
      mosqueId: details['mosque_id']?.toString(),
      category: json['category'] ?? json['content_type'],
      description: json['description'],
      imageUrl: json['image_url'],
      city: json['district'],
      state: json['state'] ?? details['state'],
      distanceMeters: _toDouble(json['distance_m']),
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      rating: _toDouble(json['rating']),
    );
  }

  static double? _toDouble(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');
}
