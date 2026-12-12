import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import '../models/activity_record.dart';

/// Location permission and service readiness check result.
enum LocationAvailability {
  ready,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
}

/// Abstract GPS data source allowing real [Geolocator] and test mocks.
abstract class LocationDataSource {
  Future<LocationAvailability> ensureReady();
  Stream<RoutePoint> positionStream();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

/// Production [LocationDataSource] backed by `package:geolocator`.
class GeolocatorLocationDataSource implements LocationDataSource {
  const GeolocatorLocationDataSource();

  @override
  Future<LocationAvailability> ensureReady() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationAvailability.serviceDisabled;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      return LocationAvailability.permissionDenied;
    }
    if (permission == LocationPermission.deniedForever) {
      return LocationAvailability.permissionDeniedForever;
    }

    return LocationAvailability.ready;
  }

  @override
  Stream<RoutePoint> positionStream() {
    const settings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 2,
    );
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (pos) => RoutePoint(
        latitude: pos.latitude,
        longitude: pos.longitude,
        timestamp: pos.timestamp,
        accuracyMeters: pos.accuracy,
      ),
    );
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

/// Pure geospatial math & GPS sample validation helpers.
class GeoDistanceCalculator {
  const GeoDistanceCalculator._();

  static const double earthRadiusMeters = 6371000.0;
  static const double defaultMaxAccuracyMeters = 25.0;
  static const double minStepDisplacementMeters = 2.0;
  static const double maxPlausibleSpeedMps = 12.0; // ~43.2 km/h sprint cap

  /// Great-circle distance in meters using the Haversine formula.
  static double haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final rLat1 = _toRadians(lat1);
    final rLat2 = _toRadians(lat2);

    final sinHalfLat = math.sin(dLat / 2);
    final sinHalfLng = math.sin(dLng / 2);

    final a =
        (sinHalfLat * sinHalfLat) +
        (math.cos(rLat1) * math.cos(rLat2) * sinHalfLng * sinHalfLng);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;

  /// Validates latitude, longitude, and optional accuracy threshold.
  static bool isValidCoordinate(
    RoutePoint point, {
    double maxAccuracyMeters = defaultMaxAccuracyMeters,
  }) {
    if (!point.latitude.isFinite || !point.longitude.isFinite) {
      return false;
    }
    if (point.latitude < -90 || point.latitude > 90) {
      return false;
    }
    if (point.longitude < -180 || point.longitude > 180) {
      return false;
    }
    // Reject null-island fallback (0, 0).
    if (point.latitude == 0.0 && point.longitude == 0.0) {
      return false;
    }
    final acc = point.accuracyMeters;
    if (acc != null && (!acc.isFinite || acc <= 0 || acc > maxAccuracyMeters)) {
      return false;
    }
    return true;
  }

  /// Evaluates a candidate [next] coordinate against [previous] valid point.
  /// Returns accepted segment distance in meters, or `null` if rejected as drift/spike.
  static double? evaluateSegmentDistance({
    required RoutePoint? previous,
    required RoutePoint next,
    double maxAccuracyMeters = defaultMaxAccuracyMeters,
  }) {
    if (!isValidCoordinate(next, maxAccuracyMeters: maxAccuracyMeters)) {
      return null;
    }
    if (previous == null) {
      return 0.0;
    }

    final distanceMeters = haversineMeters(
      previous.latitude,
      previous.longitude,
      next.latitude,
      next.longitude,
    );

    if (distanceMeters < minStepDisplacementMeters) {
      return null;
    }

    final elapsedSeconds =
        next.timestamp.difference(previous.timestamp).inMilliseconds / 1000.0;
    if (elapsedSeconds > 0) {
      final speedMps = distanceMeters / elapsedSeconds;
      if (speedMps > maxPlausibleSpeedMps) {
        return null;
      }
    }

    return distanceMeters;
  }
}
