import 'destination_model.dart';

class MosqueModel extends DestinationModel {
  MosqueModel({
    required super.id,
    required super.name,
    super.description,
    super.imageUrl,
    super.city,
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

  static double? _toDouble(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');
}
