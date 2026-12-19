import 'destination_model.dart';

class MosqueModel extends DestinationModel {
  MosqueModel({
    required super.id,
    required super.name,
    super.description,
    super.imageUrl,
    super.city,
    super.state,
    super.distanceMeters,
    super.latitude,
    super.longitude,
    super.rating,
    this.address,
    this.phone,
    this.email,
    this.website,
    this.capacity,
    this.yearBuilt,
    this.architecture,
    this.uniqueness,
    this.imageUrls = const [],
  });

  final String? address;
  final String? phone;
  final String? email;
  final String? website;
  final String? capacity;
  final String? yearBuilt;
  final String? architecture;
  final String? uniqueness;
  final List<String> imageUrls;

  factory MosqueModel.fromJson(Map<String, dynamic> json) {
    return MosqueModel(
      id: json['id'],
      name: json['name'] ?? 'Unknown Mosque',
      description: json['description'],
      imageUrl: json['image_url'],
      city: json['city'],
      state: json['state'],
      distanceMeters: _toDouble(json['distance_m']),
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      rating: _toDouble(json['rating']),
      address: json['address'],
      phone: json['phone'],
      email: json['email'],
      website: json['website'],
      capacity: json['capacity'],
      yearBuilt: json['year_built'],
      architecture: json['architecture'],
      uniqueness: json['uniqueness'],
    );
  }

  factory MosqueModel.fromContent(Map<String, dynamic> json) {
    final details = Map<String, dynamic>.from(json['extra_details'] as Map? ?? const {});
    final imageUrls = List<String>.from(details['image_urls'] as List? ?? const []);
    return MosqueModel(
      id: json['id'],
      name: json['title'] ?? 'Unknown Mosque',
      description: json['description'],
      imageUrl: json['image_url'],
      city: json['district'],
      state: json['state'] ?? details['state'],
      distanceMeters: _toDouble(json['distance_m']),
      latitude: _toDouble(json['latitude']),
      longitude: _toDouble(json['longitude']),
      rating: _toDouble(json['rating']),
      address: details['address'],
      phone: details['phone'],
      email: details['email'],
      website: details['website'],
      capacity: details['capacity'],
      yearBuilt: details['year_built'],
      architecture: details['architecture'],
      uniqueness: details['uniqueness'],
      imageUrls: imageUrls,
    );
  }

  static double? _toDouble(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');
}
