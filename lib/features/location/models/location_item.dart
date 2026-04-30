import 'package:latlong2/latlong.dart';

class LocationItem {
  const LocationItem({
    required this.id,
    required this.name,
    required this.category,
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
  final String category;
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
      category: json['category']?.toString() ?? '',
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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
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
