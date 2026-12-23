import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class DetectedLocation {
  const DetectedLocation({required this.street, required this.city, required this.postalCode});
  final String street;
  final String city;
  final String postalCode;
}

class LocationService {
  static final _geocoder = Geocoding();

  /// Requests the Android/iOS location permission without reading a position.
  /// This is used on first entry so address detection is ready when the user
  /// reaches checkout; the actual GPS lookup still happens on demand.
  static Future<LocationPermission> requestPermissionOnLaunch() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission;
  }

  static Future<DetectedLocation> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      // Take the user directly to Android's location settings instead of
      // silently failing when the device-wide switch is disabled.
      await Geolocator.openLocationSettings();
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationException('Turn on location services to detect your address.');
      }
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) throw const LocationException('Location permission was denied. You can enter the address manually.');
    if (permission == LocationPermission.deniedForever) throw const LocationException('Location permission is blocked. Enable it in Settings or enter the address manually.');
    final position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
    return _fromCoordinates(position.latitude, position.longitude);
  }

  static Future<DetectedLocation> search(String query) async {
    final locations = await _geocoder.locationFromAddress(query.trim());
    if (locations.isEmpty) throw const LocationException('No matching location found.');
    final location = locations.first;
    return _fromCoordinates(location.latitude, location.longitude);
  }

  static Future<DetectedLocation> _fromCoordinates(double latitude, double longitude) async {
    final places = await _geocoder.placemarkFromCoordinates(latitude, longitude);
    if (places.isEmpty) throw const LocationException('Could not read the address for this location.');
    final place = places.first;
    final street = [place.name, place.subLocality, place.thoroughfare].whereType<String>().where((v) => v.trim().isNotEmpty).toSet().join(', ');
    return DetectedLocation(street: street.isEmpty ? 'Pinned location' : street, city: place.locality?.trim().isNotEmpty == true ? place.locality!.trim() : 'Chennai', postalCode: place.postalCode?.trim().isNotEmpty == true ? place.postalCode!.trim() : '');
  }
}

class LocationException implements Exception {
  const LocationException(this.message);
  final String message;
}
