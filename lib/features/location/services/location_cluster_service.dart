import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../models/location_item.dart';
import '../models/map_cluster.dart';

abstract class LocationClusterService {
  List<MapCluster> buildClusters({
    required List<LocationItem> locations,
    required double zoom,
  });
}

class GridLocationClusterService implements LocationClusterService {
  static const int _clusterThreshold = 20;

  @override
  List<MapCluster> buildClusters({
    required List<LocationItem> locations,
    required double zoom,
  }) {
    if (locations.isEmpty) return const [];

    if (zoom >= 15) {
      return locations
          .map((item) => MapCluster(center: item.latLng, items: [item]))
          .toList(growable: false);
    }

    final scale = math.pow(2, (zoom - 10).clamp(0, 12)).toDouble();
    final cellSize = 0.08 / scale;
    final buckets = <String, List<LocationItem>>{};

    for (final item in locations) {
      final row = (item.latitude / cellSize).floor();
      final col = (item.longitude / cellSize).floor();
      final key = '$row:$col';
      buckets.putIfAbsent(key, () => []).add(item);
    }

    final result = <MapCluster>[];
    for (final bucket in buckets.values) {
      if (bucket.length > _clusterThreshold) {
        final avgLat =
            bucket.map((item) => item.latitude).reduce((a, b) => a + b) /
                bucket.length;
        final avgLng =
            bucket.map((item) => item.longitude).reduce((a, b) => a + b) /
                bucket.length;

        result.add(MapCluster(center: LatLng(avgLat, avgLng), items: bucket));
        continue;
      }

      result.addAll(
        bucket.map((item) => MapCluster(center: item.latLng, items: [item])),
      );
    }
    return result;
  }
}
