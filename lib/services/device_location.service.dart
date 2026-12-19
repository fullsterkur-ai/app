import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Thrown when the device cannot give a usable place name. [message] is already
/// written for the athlete.
class DeviceLocationException implements Exception {
  const DeviceLocationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Resolves the city the athlete is currently in, so outdoor weather can be
/// fetched without typing a city name.
///
/// The weather endpoint takes a city, not coordinates, so the position is
/// reverse-geocoded here. Kept behind a class so tests can substitute it.
class DeviceLocationService {
  const DeviceLocationService();

  /// Returns the current city name, asking for location permission if needed.
  Future<String> currentCity() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const DeviceLocationException(
        'Turn on location to use your current position.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const DeviceLocationException(
        'Allow location in system settings, or enter a city instead.',
      );
    }
    if (permission == LocationPermission.denied) {
      throw const DeviceLocationException(
        'Location permission is needed, or enter a city instead.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 20),
      ),
    );

    final places = await Geocoding().placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );
    final city = places
        .map(
          (p) => p.locality ?? p.subAdministrativeArea ?? p.administrativeArea,
        )
        .firstWhere(
          (name) => name != null && name.trim().isNotEmpty,
          orElse: () => null,
        );
    if (city == null) {
      throw const DeviceLocationException(
        'Could not name your location. Enter a city instead.',
      );
    }
    return city.trim();
  }
}
