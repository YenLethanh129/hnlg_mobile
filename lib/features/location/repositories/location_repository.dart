import 'package:dio/dio.dart';
import 'package:flutter_map/flutter_map.dart';

import '../models/location_item.dart';
import '../models/location_review.dart';
import '../models/search_filters.dart';

abstract class LocationRepository {
  Future<List<String>> getParentCategories();
  Future<List<String>> getCategoriesByParent(String parent);

  Future<List<LocationItem>> searchLocations({
    required LatLngBounds bounds,
    required SearchFilters filters,
  });

  Future<List<LocationReview>> getReviews(int locationId);

  Future<void> createReview({
    required int locationId,
    required String sentiment,
    required String comment,
  });
}

class ApiLocationRepository implements LocationRepository {
  ApiLocationRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<String>> getParentCategories() async {
    print('[API] GET /api/categories/parents');
    
    final response = await _dio.get<List<dynamic>>('/api/categories/parents');
    
    print('[API] Response status: ${response.statusCode}');
    print('[API] Response data: ${response.data}');
    
    final payload = response.data ?? const [];
    return payload
        .map((item) => item.toString().trim().toLowerCase())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  @override
  Future<List<String>> getCategoriesByParent(String parent) async {
    final parentPath = parent.trim().toLowerCase();
    print('[API] GET /api/categories/$parentPath');
    
    final response =
        await _dio.get<Map<String, dynamic>>('/api/categories/$parentPath');
    
    print('[API] Response status: ${response.statusCode}');
    print('[API] Response data: ${response.data}');
    
    final payload = response.data ?? const {};
    final categories = payload['categories'];
    if (categories is! List) return const [];
    return categories.map((item) => item.toString()).toList(growable: false);
  }

  @override
  Future<List<LocationItem>> searchLocations({
    required LatLngBounds bounds,
    required SearchFilters filters,
  }) async {
    final Map<String, dynamic> body = {
      'minLat': bounds.southWest.latitude,
      'minLon': bounds.southWest.longitude,
      'maxLat': bounds.northEast.latitude,
      'maxLon': bounds.northEast.longitude,
    };

    if (filters.apiCategory != null) {
      final mappedCategory = _toApiCategory(
        filters.apiCategory!,
        parentCategory: filters.parentCategoryKey,
      );
      if (mappedCategory != null) {
        body['category'] = mappedCategory;
      }
    }
    if (filters.priceMinVnd != null) {
      body['priceMinVnd'] = filters.priceMinVnd;
    }
    if (filters.priceMaxVnd != null) {
      body['priceMaxVnd'] = filters.priceMaxVnd;
    }

    print('[API] POST /api/locations/search');
    print('[API] Request body: $body');
    print('[API] Filters: parent=${filters.parentCategoryKey}, category=${filters.category}, apiCategory=${filters.apiCategory}');
    
    final response =
        await _dio.post<List<dynamic>>('/api/locations/search', data: body);
    
    print('[API] Response status: ${response.statusCode}');
    print('[API] Response data length: ${(response.data as List?)?.length ?? 0}');
    
    final payload = response.data ?? const [];

    final locations = payload
        .whereType<Map>()
        .map((item) => LocationItem.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);

    final query = filters.query.trim().toLowerCase();
    if (query.isEmpty) {
      return locations;
    }

    return locations
        .where((item) => item.name.toLowerCase().contains(query))
        .toList(growable: false);
  }

  @override
  Future<List<LocationReview>> getReviews(int locationId) async {
    final response =
        await _dio.get<List<dynamic>>('/api/locations/$locationId/reviews');
    final payload = response.data ?? const [];
    return payload
        .whereType<Map>()
        .map((item) => LocationReview.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  @override
  Future<void> createReview({
    required int locationId,
    required String sentiment,
    required String comment,
  }) async {
    await _dio.post<Map<String, dynamic>>(
      '/api/locations/$locationId/reviews',
      data: {
        'sentiment': sentiment,
        'comment': comment,
      },
    );
  }

  String? _toApiCategory(String raw, {String? parentCategory}) {
    const allowed = {
      'CHILL',
      'FOOD',
      'DRINK',
      'SHOPPING',
      'SPA',
      'HOTEL',
      'BANH_MI',
      'CA_PHE',
    };

    final normalized = _normalizeCategory(raw);
    const mapping = <String, String>{
      'food': 'FOOD',
      'drink': 'DRINK',
      'hotel': 'HOTEL',
      'shopping': 'SHOPPING',
      'chill': 'CHILL',
      'spa': 'SPA',
      'banhmi': 'BANH_MI',
      'caphe': 'CA_PHE',
    };

    if (mapping.containsKey(normalized)) {
      return mapping[normalized]!;
    }

    final cleaned = normalized.replaceAll(RegExp(r'[^a-z0-9]'), '').toUpperCase();
    if (allowed.contains(cleaned)) {
      return cleaned;
    }

    if (parentCategory != null && parentCategory.trim().isNotEmpty) {
      final parentMapped = _toApiCategory(parentCategory);
      if (parentMapped != null) {
        return parentMapped;
      }
    }

    return null;
  }

  String _normalizeCategory(String raw) {
    var value = raw.toLowerCase().trim();
    const replacements = {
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

    replacements.forEach((from, to) {
      value = value.replaceAll(from, to);
    });
    value = value.replaceAll('_', '');
    value = value.replaceAll(' ', '');
    return value;
  }
}
