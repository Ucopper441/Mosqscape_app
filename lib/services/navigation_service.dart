import 'package:url_launcher/url_launcher.dart';

class NavigationService {
  /// Opens the named destination in Google Maps. This works even when the
  /// app's static catalogue does not have latitude and longitude values.
  static Future<void> openGoogleMapsSearch({
    required String placeName,
    String? city,
  }) async {
    final query = city?.trim().isNotEmpty == true ? '$placeName, $city' : placeName;
    final googleMapsUrl = Uri.https(
      'www.google.com',
      '/maps/search/',
      {'api': '1', 'query': query},
    );
    if (!await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not open Google Maps.');
    }
  }

  /// Launches an external map application using the target coordinates.
  static Future<void> openMapNavigation({
    required double latitude,
    required double longitude,
    required String placeName,
  }) async {
    final Uri googleMapsUrl = Uri.https(
      'www.google.com',
      '/maps/dir/',
      {
        'api': '1',
        'destination': '$latitude,$longitude',
        'travelmode': 'driving',
      },
    );

    final Uri wazeUrl = Uri.parse(
      'https://waze.com/ul?ll=$latitude,$longitude&navigate=yes',
    );

    try {
      // Using LaunchMode.externalApplication ensures it forces the OS to open the native app, not a webview.
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(wazeUrl)) {
        await launchUrl(wazeUrl, mode: LaunchMode.externalApplication);
      } else {
        throw Exception('No compatible map application found.');
      }
    } catch (e) {
      throw Exception('NavigationService Error: $e');
    }
  }
}
