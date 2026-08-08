import 'dart:math' as math;

/// Calculates straight-line distances between two geographic coordinates.
class DistanceService {
  const DistanceService();

  double? calculateKilometres({
    required double? fromLatitude,
    required double? fromLongitude,
    required double? toLatitude,
    required double? toLongitude,
  }) {
    if ([fromLatitude, fromLongitude, toLatitude, toLongitude].contains(null)) {
      return null;
    }

    const earthRadiusKm = 6371.0;
    final latitudeDelta = _toRadians(toLatitude! - fromLatitude!);
    final longitudeDelta = _toRadians(toLongitude! - fromLongitude!);
    final a = math.sin(latitudeDelta / 2) * math.sin(latitudeDelta / 2) +
        math.cos(_toRadians(fromLatitude)) *
            math.cos(_toRadians(toLatitude)) *
            math.sin(longitudeDelta / 2) *
            math.sin(longitudeDelta / 2);
    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  double _toRadians(double degrees) => degrees * math.pi / 180;
}
