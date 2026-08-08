/// Shared information shown by mosque and place detail pages.
abstract class DestinationModel {
  const DestinationModel({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    this.city,
    this.latitude,
    this.longitude,
    this.rating,
  });

  final dynamic id;
  final String name;
  final String? description;
  final String? imageUrl;
  final String? city;
  final double? latitude;
  final double? longitude;
  final double? rating;
}
