class LocationReview {
  const LocationReview({
    required this.id,
    required this.locationId,
    required this.sentiment,
    required this.comment,
    required this.imageUrl,
    required this.createdAt,
  });

  final String id;
  final int locationId;
  final String sentiment;
  final String comment;
  final String imageUrl;
  final DateTime? createdAt;

  factory LocationReview.fromJson(Map<String, dynamic> json) {
    final createdAtRaw = json['createdAt']?.toString();
    return LocationReview(
      id: json['id']?.toString() ?? '',
      locationId: (json['locationId'] as num?)?.toInt() ?? 0,
      sentiment: json['sentiment']?.toString() ?? '',
      comment: json['comment']?.toString() ?? '',
      imageUrl: json['imageUrl']?.toString() ?? '',
      createdAt: createdAtRaw == null ? null : DateTime.tryParse(createdAtRaw),
    );
  }
}
