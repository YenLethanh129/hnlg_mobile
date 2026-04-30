import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/config/env_config.dart';

abstract class DeviceLocationService {
  Future<LatLng?> tryGetCurrentLocation();
  Future<LatLng> getCurrentOrFallback(LatLng fallback);
}

class GeolocatorDeviceLocationService implements DeviceLocationService {
  @override
  Future<LatLng?> tryGetCurrentLocation() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    final position = await Geolocator.getCurrentPosition();
    return LatLng(position.latitude, position.longitude);
  }

  @override
  Future<LatLng> getCurrentOrFallback(LatLng fallback) async {
    final myLat = EnvConfig.myLat;
    final myLon = EnvConfig.myLon;
    if (myLat != null && myLon != null) {
      return LatLng(myLat, myLon);
    }
    return await tryGetCurrentLocation() ?? fallback;
  }
}
