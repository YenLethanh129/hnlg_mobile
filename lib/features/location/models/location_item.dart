import 'package:latlong2/latlong.dart';

class LocationItem {
  const LocationItem({
    required this.id,
    required this.name,
    required this.attribute,
    required this.categories,
    required this.priceMinVnd,
    required this.priceMaxVnd,
    required this.thumbnail,
    required this.description,
    required this.rating,
    required this.likeCount,
    required this.dislikeCount,
    required this.latitude,
    required this.longitude,
    required this.googleMapsDirectionUrl,
  });

  final int id;
  final String name;
  final String attribute;
  final List<String> categories;
  final int priceMinVnd;
  final int priceMaxVnd;
  final String? thumbnail;
  final String? description;
  final double rating;
  final int likeCount;
  final int dislikeCount;
  final double latitude;
  final double longitude;
  final String googleMapsDirectionUrl;

  LatLng get latLng => LatLng(latitude, longitude);

  factory LocationItem.fromJson(Map<String, dynamic> json) {
    return LocationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      attribute: json['attribute']?.toString() ?? '',
      categories: _parseCategories(json['categories']),
      priceMinVnd: (json['priceMinVnd'] as num?)?.toInt() ?? 0,
      priceMaxVnd: (json['priceMaxVnd'] as num?)?.toInt() ?? 0,
      thumbnail: json['thumbnail']?.toString(),
      description: json['description']?.toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      likeCount:
          (json['likeCount'] as num?)?.toInt() ??
          (json['like'] as num?)?.toInt() ??
          0,
      dislikeCount:
          (json['dislikeCount'] as num?)?.toInt() ??
          (json['dislike'] as num?)?.toInt() ??
          0,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      googleMapsDirectionUrl: json['googleMapsDirectionUrl']?.toString() ?? '',
    );
  }

  static List<String> _parseCategories(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    if (value is String && value.isNotEmpty) {
      return [value];
    }
    return [];
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'attribute': attribute,
      'categories': categories,
      'priceMinVnd': priceMinVnd,
      'priceMaxVnd': priceMaxVnd,
      'thumbnail': thumbnail,
      'description': description,
      'rating': rating,
      'likeCount': likeCount,
      'dislikeCount': dislikeCount,
      'latitude': latitude,
      'longitude': longitude,
      'googleMapsDirectionUrl': googleMapsDirectionUrl,
    };
  }
}
