import 'package:latlong2/latlong.dart';

import 'location_item.dart';

class MapCluster {
  const MapCluster({
    required this.center,
    required this.items,
  });

  final LatLng center;
  final List<LocationItem> items;

  bool get isCluster => items.length > 1;
  int get count => items.length;
}
