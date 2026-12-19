import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/destination_model.dart';

enum TravelMode { driving, walking, transit }

class NavigationService {
  static LatLng? point(DestinationModel place) {
    final lat = place.latitude, lon = place.longitude;
    if (lat == null ||
        lon == null ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat.abs() > 90 ||
        lon.abs() > 180 ||
        (lat == 0 && lon == 0)) {
      return null;
    }
    return LatLng(lat, lon);
  }

  static String location(DestinationModel place) => [
    place.city,
    place.state,
    'Malaysia',
  ].whereType<String>().where((s) => s.trim().isNotEmpty).toSet().join(', ');

  static String _target(DestinationModel place) {
    final pin = point(place);
    return pin == null
        ? '${place.name}, ${location(place)}'
        : '${pin.latitude},${pin.longitude}';
  }

  // Omitting origin lets the map provider request the user's location itself.
  static Uri directions(
    DestinationModel destination,
    TravelMode mode, {
    DestinationModel? origin,
  }) => Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    if (origin != null) 'origin': _target(origin),
    'destination': _target(destination),
    'travelmode': mode.name,
  });

  static Uri? waze(DestinationModel destination) {
    if (point(destination) == null) return null;
    return Uri.https('waze.com', '/ul', {
      'll': _target(destination),
      'navigate': 'yes',
    });
  }

  static Uri search(String query) => Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': query},
  );

  static Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<void> openGoogleMapsSearch({
    required String placeName,
    String? city,
  }) async {
    final query = city?.trim().isNotEmpty == true
        ? '$placeName, $city'
        : placeName;
    if (!await open(search(query))) {
      throw Exception('Could not open Google Maps.');
    }
  }
}
