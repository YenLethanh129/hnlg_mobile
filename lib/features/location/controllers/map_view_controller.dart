import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/location_item.dart';
import '../models/map_cluster.dart';
import '../models/search_filters.dart';
import '../repositories/location_repository.dart';
import '../services/location_cluster_service.dart';
import '../services/location_service.dart';

class MapViewController extends ChangeNotifier {
  MapViewController({
    required LocationRepository locationRepository,
    required DeviceLocationService locationService,
    required LocationClusterService clusterService,
  })  : _locationRepository = locationRepository,
        _locationService = locationService,
        _clusterService = clusterService;

  final LocationRepository _locationRepository;
  final DeviceLocationService _locationService;
  final LocationClusterService _clusterService;

  final LatLng _fallbackLocation = const LatLng(10.7769, 106.7009);
  final Distance _distance = const Distance();

  SearchFilters _filters = SearchFilters.empty;
  LatLng _userLocation = const LatLng(10.7769, 106.7009);
  List<LocationItem> _locations = const [];
  List<MapCluster> _clusters = const [];
  String? _attribute;
  List<String> _attributes = const [];
  List<String> _categories = const [];
  bool _isCategoryLoading = true;
  bool _isLoading = false;
  bool _isMapReady = false;
  double _zoom = 14;
  LatLngBounds? _lastBounds;
  Timer? _debounce;

  SearchFilters get filters => _filters;
  LatLng get userLocation => _userLocation;
  List<LocationItem> get locations => _locations;
  List<MapCluster> get clusters => _clusters;
  String? get attribute => _attribute;
  List<String> get attributes => _attributes;
  List<String> get categories => _categories;
  bool get isCategoryLoading => _isCategoryLoading;
  bool get isLoading => _isLoading;

  Future<void> initialize() async {
    _isCategoryLoading = true;
    unawaited(refreshUserLocation());
    try {
      await _loadCategories();
    } on Exception {
      _locations = const [];
      _attribute = null;
      _attributes = const [];
      _categories = const [];
    } finally {
      _isCategoryLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshUserLocation() async {
    _userLocation = await _locationService.getCurrentOrFallback(_fallbackLocation);
    notifyListeners();
  }

  Future<bool> refreshUserLocationStrict() async {
    final current = await _locationService.tryGetCurrentLocation();
    if (current == null) {
      return false;
    }
    _userLocation = current;
    notifyListeners();
    return true;
  }

  void onMapReady({
    required LatLngBounds bounds,
    required double zoom,
  }) {
    _isMapReady = true;
    _zoom = zoom;
    _lastBounds = bounds;
    if (_filters.attribute != null) {
      _fetch(bounds);
    }
  }

  void onViewportChanged({
    required LatLngBounds bounds,
    required double zoom,
  }) {
    if (!_isMapReady) return;
    _zoom = zoom;
    _lastBounds = bounds;

    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _fetch(bounds),
    );
  }

  Future<void> applyFilters({
    required SearchFilters filters,
    required LatLngBounds bounds,
    required double zoom,
  }) async {
    _filters = filters;
    _zoom = zoom;
    notifyListeners();
    await _fetch(bounds);
  }

  Future<void> selectParentCategory({
    required String parentCategory,
    required LatLngBounds bounds,
    required double zoom,
  }) async {
    final normalizedParent = parentCategory.trim().toLowerCase();
    if (normalizedParent == _attribute &&
        _filters.attribute == normalizedParent &&
        _locations.isNotEmpty) {
      return;
    }

    _isCategoryLoading = true;
    notifyListeners();

    _attribute = normalizedParent;
    _filters = SearchFilters(
      query: _filters.query,
      attribute: normalizedParent,
      category: null,
      priceMinVnd: _filters.priceMinVnd,
      priceMaxVnd: _filters.priceMaxVnd,
    );
    try {
      _categories =
          await _locationRepository.getCategoriesByAttribute(normalizedParent);
    } on Exception {
      _categories = const [];
    } finally {
      _isCategoryLoading = false;
    }
    _zoom = zoom;
    notifyListeners();
    await _fetch(bounds);
  }

  Future<void> _loadCategories() async {
    final attrs = await _locationRepository.getAttribute();
    _attributes = attrs;
    if (attrs.isNotEmpty) {
      _attribute = attrs.first;
      _filters = _filters.copyWith(
        parentCategoryKey: _attribute,
        clearCategory: true,
      );
      try {
        _categories =
            await _locationRepository.getCategoriesByAttribute(_attribute!);
      } on Exception {
        _categories = const [];
      }
      
      // After loading categories, fetch locations if map is ready
      if (_isMapReady && _lastBounds != null) {
        await _fetch(_lastBounds!);
      }
    }
  }

  Future<void> _fetch(LatLngBounds bounds) async {
    _isLoading = true;
    notifyListeners();

    late List<LocationItem> fetched;
    try {
      fetched = await _locationRepository.searchLocations(
        bounds: bounds,
        filters: _filters,
      );
      final processed = await compute(
        _processLocationsInIsolate,
        _LocationProcessInput(
          locations: fetched.map((item) => item.toJson()).toList(growable: false),
          attribute: _attribute,
          category: _filters.category,
          categories: _categories,
          userLatitude: _userLocation.latitude,
          userLongitude: _userLocation.longitude,
          radiusMeters: _radiusMetersForZoom(_zoom),
          zoom: _zoom,
        ),
      );

      _locations = processed.locations
          .map((item) => LocationItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
      _clusters = processed.clusters
          .map((cluster) {
            final clusterItems = cluster.items
                .map((item) => LocationItem.fromJson(Map<String, dynamic>.from(item)))
                .toList(growable: false);
            return MapCluster(
              center: LatLng(cluster.centerLatitude, cluster.centerLongitude),
              items: clusterItems,
            );
          })
          .toList(growable: false);
    } on Exception {
      _locations = _applyCategoryAndRadiusFilters(fetched);
      _clusters = _clusterService.buildClusters(
        locations: _locations,
        zoom: _zoom,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<LocationItem> _applyCategoryAndRadiusFilters(List<LocationItem> items) {
    final filteredByCategory = items.where(_matchesCategory).toList(growable: false);
    final radiusMeters = _radiusMetersForZoom(_zoom);

    return filteredByCategory.where((item) {
      final meter =
          _distance.as(LengthUnit.Meter, _userLocation, item.latLng);
      return meter <= radiusMeters;
    }).toList(growable: false);
  }

  bool _matchesCategory(LocationItem item) {
    final selectedParent = _attribute;
    if (selectedParent == null || selectedParent.trim().isEmpty) return true;

    final itemCategories = item.categories.map(_normalizeCategory).toSet();
    final selectedChild = _filters.category;

    if (selectedChild != null && selectedChild.trim().isNotEmpty) {
      final normalizedChild = _normalizeCategory(selectedChild);
      return itemCategories.contains(normalizedChild);
    }

    if (_categories.isEmpty) {
      return itemCategories.contains(_normalizeCategory(selectedParent));
    }

    final accepted =
        _categories.map(_normalizeCategory).toSet();
    accepted.add(_normalizeCategory(selectedParent));
    return itemCategories.any((cat) => accepted.contains(cat));
  }

  String _normalizeCategory(String raw) {
    var value = raw.toLowerCase().trim();
    _normalizeReplacements.forEach((from, to) {
      value = value.replaceAll(from, to);
    });

    value = value.replaceAll('_', '');
    value = value.replaceAll(' ', '');
    value = value.replaceAll(RegExp(r'[^a-z0-9]'), '');
    return value;
  }

  double _radiusMetersForZoom(double zoom) {
    if (zoom >= 14) return 10000;
    final factor = math.pow(2, (14 - zoom).clamp(0, 6)).toDouble();
    return (10000 * factor).clamp(10000, 320000).toDouble();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

class _LocationProcessInput {
  const _LocationProcessInput({
    required this.locations,
    required this.attribute,
    required this.category,
    required this.categories,
    required this.userLatitude,
    required this.userLongitude,
    required this.radiusMeters,
    required this.zoom,
  });

  final List<Map<String, dynamic>> locations;
  final String? attribute;
  final String? category;
  final List<String> categories;
  final double userLatitude;
  final double userLongitude;
  final double radiusMeters;
  final double zoom;
}

class _ClusterPayload {
  const _ClusterPayload({
    required this.centerLatitude,
    required this.centerLongitude,
    required this.items,
  });

  final double centerLatitude;
  final double centerLongitude;
  final List<Map<String, dynamic>> items;
}

class _LocationProcessOutput {
  const _LocationProcessOutput({
    required this.locations,
    required this.clusters,
  });

  final List<Map<String, dynamic>> locations;
  final List<_ClusterPayload> clusters;
}

const Map<String, String> _normalizeReplacements = {
  'à': 'a',
  'á': 'a',
  'ạ': 'a',
  'ả': 'a',
  'ã': 'a',
  'ă': 'a',
  'ằ': 'a',
  'ắ': 'a',
  'ặ': 'a',
  'ẳ': 'a',
  'ẵ': 'a',
  'â': 'a',
  'ầ': 'a',
  'ấ': 'a',
  'ậ': 'a',
  'ẩ': 'a',
  'ẫ': 'a',
  'è': 'e',
  'é': 'e',
  'ẹ': 'e',
  'ẻ': 'e',
  'ẽ': 'e',
  'ê': 'e',
  'ề': 'e',
  'ế': 'e',
  'ệ': 'e',
  'ể': 'e',
  'ễ': 'e',
  'ì': 'i',
  'í': 'i',
  'ị': 'i',
  'ỉ': 'i',
  'ĩ': 'i',
  'ò': 'o',
  'ó': 'o',
  'ọ': 'o',
  'ỏ': 'o',
  'õ': 'o',
  'ô': 'o',
  'ồ': 'o',
  'ố': 'o',
  'ộ': 'o',
  'ổ': 'o',
  'ỗ': 'o',
  'ơ': 'o',
  'ờ': 'o',
  'ớ': 'o',
  'ợ': 'o',
  'ở': 'o',
  'ỡ': 'o',
  'ù': 'u',
  'ú': 'u',
  'ụ': 'u',
  'ủ': 'u',
  'ũ': 'u',
  'ư': 'u',
  'ừ': 'u',
  'ứ': 'u',
  'ự': 'u',
  'ử': 'u',
  'ữ': 'u',
  'ỳ': 'y',
  'ý': 'y',
  'ỵ': 'y',
  'ỷ': 'y',
  'ỹ': 'y',
  'đ': 'd',
};

_LocationProcessOutput _processLocationsInIsolate(_LocationProcessInput input) {
  final selectedParent = input.attribute?.trim();
  final selectedChild = input.category?.trim();
  final accepted = input.categories.map(_normalizeCategoryStatic).toSet();
  if (selectedParent != null && selectedParent.isNotEmpty) {
    accepted.add(_normalizeCategoryStatic(selectedParent));
  }

  bool matchCategory(Map<String, dynamic> item) {
    if (selectedParent == null || selectedParent.isEmpty) {
      return true;
    }
    final itemAttribute = _normalizeCategoryStatic(item['attribute']?.toString() ?? '');
    if (itemAttribute == selectedParent) {
      return true;
    }
    final categoriesList = item['categories'] as List?;
    final itemCategories = categoriesList
            ?.map((e) => _normalizeCategoryStatic(e.toString()))
            .toSet() ??
        <String>{};
    if (selectedChild != null && selectedChild.isNotEmpty) {
      final normalizedChild = _normalizeCategoryStatic(selectedChild);
      return itemCategories.contains(normalizedChild);
    }
    if (accepted.isEmpty) {
      return itemCategories.contains(_normalizeCategoryStatic(selectedParent));
    }
    return itemCategories.any((cat) => accepted.contains(cat));
  }

  final filtered = input.locations.where((item) {
    if (!matchCategory(item)) return false;
    final lat = (item['latitude'] as num?)?.toDouble() ?? 0;
    final lon = (item['longitude'] as num?)?.toDouble() ?? 0;
    final meter = _distanceMeters(
      input.userLatitude,
      input.userLongitude,
      lat,
      lon,
    );
    return meter <= input.radiusMeters;
  }).toList(growable: false);

  final clusters = _buildClustersStatic(filtered, input.zoom);
  return _LocationProcessOutput(locations: filtered, clusters: clusters);
}

List<_ClusterPayload> _buildClustersStatic(
  List<Map<String, dynamic>> locations,
  double zoom,
) {
  const clusterThreshold = 20;
  if (locations.isEmpty) {
    return const [];
  }
  if (zoom >= 15) {
    return locations
        .map((item) => _ClusterPayload(
              centerLatitude: (item['latitude'] as num?)?.toDouble() ?? 0,
              centerLongitude: (item['longitude'] as num?)?.toDouble() ?? 0,
              items: [item],
            ))
        .toList(growable: false);
  }

  final scale = math.pow(2, (zoom - 10).clamp(0, 12)).toDouble();
  final cellSize = 0.08 / scale;
  final buckets = <String, List<Map<String, dynamic>>>{};

  for (final item in locations) {
    final lat = (item['latitude'] as num?)?.toDouble() ?? 0;
    final lon = (item['longitude'] as num?)?.toDouble() ?? 0;
    final row = (lat / cellSize).floor();
    final col = (lon / cellSize).floor();
    final key = '$row:$col';
    buckets.putIfAbsent(key, () => []).add(item);
  }

  final result = <_ClusterPayload>[];
  for (final bucket in buckets.values) {
    if (bucket.length > clusterThreshold) {
      final avgLat =
          bucket.map((item) => (item['latitude'] as num?)?.toDouble() ?? 0).reduce((a, b) => a + b) /
              bucket.length;
      final avgLng =
          bucket.map((item) => (item['longitude'] as num?)?.toDouble() ?? 0).reduce((a, b) => a + b) /
              bucket.length;
      result.add(
        _ClusterPayload(
          centerLatitude: avgLat,
          centerLongitude: avgLng,
          items: bucket,
        ),
      );
      continue;
    }

    result.addAll(
      bucket.map(
        (item) => _ClusterPayload(
          centerLatitude: (item['latitude'] as num?)?.toDouble() ?? 0,
          centerLongitude: (item['longitude'] as num?)?.toDouble() ?? 0,
          items: [item],
        ),
      ),
    );
  }
  return result;
}

String _normalizeCategoryStatic(String raw) {
  var value = raw.toLowerCase().trim();
  _normalizeReplacements.forEach((from, to) {
    value = value.replaceAll(from, to);
  });
  value = value.replaceAll('_', '');
  value = value.replaceAll(' ', '');
  value = value.replaceAll(RegExp(r'[^a-z0-9]'), '');
  return value;
}

double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371000.0;
  final dLat = _degreesToRadians(lat2 - lat1);
  final dLon = _degreesToRadians(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_degreesToRadians(lat1)) *
          math.cos(_degreesToRadians(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadius * c;
}

double _degreesToRadians(double degree) => degree * (math.pi / 180.0);
