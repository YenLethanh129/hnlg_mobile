import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../auth/controllers/auth_controller.dart';
import '../../auth/views/login_register_screen.dart';
import '../controllers/map_view_controller.dart';
import '../models/location_item.dart';
import '../models/location_review.dart';
import '../models/search_filters.dart';
import '../repositories/location_repository.dart';
import '../services/location_cluster_service.dart';
import '../services/location_service.dart';
import 'filter_panel.dart';

class MainMapScreen extends StatefulWidget {
  const MainMapScreen({
    super.key,
    required this.authController,
    required this.locationRepository,
    required this.locationService,
    required this.clusterService,
  });

  final AuthController authController;
  final LocationRepository locationRepository;
  final DeviceLocationService locationService;
  final LocationClusterService clusterService;

  @override
  State<MainMapScreen> createState() => _MainMapScreenState();
}

class _MainMapScreenState extends State<MainMapScreen>
    with WidgetsBindingObserver {
  final MapController _mapController = MapController();
  final Distance _distance = const Distance();
  late final MapViewController _viewController;
  bool _centered = false;
  bool _didApplyInitialParentFilter = false;
  bool _navigatingToLogin = false;
  Timer? _tokenHealthTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewController = MapViewController(
      locationRepository: widget.locationRepository,
      locationService: widget.locationService,
      clusterService: widget.clusterService,
    )..addListener(_onControllerChanged);
    _viewController.initialize();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_ensureSessionHealthyOrNavigate());
    });
    _tokenHealthTimer = Timer.periodic(
      const Duration(seconds: 45),
      (_) => unawaited(_ensureSessionHealthyOrNavigate()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tokenHealthTimer?.cancel();
    _viewController
      ..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_ensureSessionHealthyOrNavigate());
    }
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
    _applyInitialParentFilterIfReady();

    if (_mapController.camera.zoom > 0 && !_centered) {
      _centered = true;
      unawaited(_focusUserLocation());
    }
  }

  Future<void> _applyInitialParentFilterIfReady() async {
    if (_didApplyInitialParentFilter) return;
    final selectedParent = _viewController.selectedParentCategory;
    final canReadCamera = _mapController.camera.zoom > 0;
    if (!canReadCamera || selectedParent == null) return;
    _didApplyInitialParentFilter = true;
    await _viewController.selectParentCategory(
      parentCategory: selectedParent,
      bounds: _mapController.camera.visibleBounds,
      zoom: _mapController.camera.zoom,
    );
  }

  Future<void> _focusUserLocation({bool strict = false}) async {
    if (strict) {
      final ok = await _viewController.refreshUserLocationStrict();
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot get current location.')),
        );
        return;
      }
    }

    final currentZoom = _mapController.camera.zoom <= 0 ? 14.0 : _mapController.camera.zoom;
    final targetZoom = currentZoom < 14 ? 14.0 : currentZoom;
    _mapController.move(_viewController.userLocation, targetZoom);
    _mapController.rotate(0);
  }

  Future<void> _ensureSessionHealthyOrNavigate() async {
    if (_navigatingToLogin || !mounted) return;
    final valid = await widget.authController.ensureTokenHealthy();
    if (valid || !mounted) return;

    _navigatingToLogin = true;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => LoginRegisterScreen(
          authController: widget.authController,
          locationRepository: widget.locationRepository,
          locationService: widget.locationService,
          clusterService: widget.clusterService,
        ),
      ),
      (route) => false,
    );
  }

  Future<void> _openDirections(LocationItem item) async {
    final origin = '${_viewController.userLocation.latitude},${_viewController.userLocation.longitude}';
    final destination = '${item.latitude},${item.longitude}';
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'origin': origin,
      'destination': destination,
      'travelmode': 'driving',
    });

    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  }

  Future<void> _openLocationDetails(LocationItem item) async {
    final distanceMeter = _distance
        .as(LengthUnit.Meter, _viewController.userLocation, item.latLng)
        .round();
    final formattedPrice = '${item.priceMinVnd} - ${item.priceMaxVnd} VND';

    Future<List<LocationReview>> reviewsFuture =
        widget.locationRepository.getReviews(item.id);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: double.infinity,
                        height: 160,
                        child: _locationImage(
                          item,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('${item.category} • $formattedPrice'),
                    if ((item.description ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(item.description!.trim()),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.star, size: 18, color: Colors.amber),
                        const SizedBox(width: 4),
                        Text('Rate: ${item.rating.toStringAsFixed(1)}'),
                        const SizedBox(width: 16),
                        const Icon(Icons.thumb_up, size: 18, color: Colors.green),
                        const SizedBox(width: 4),
                        Text('${item.likeCount}'),
                        const SizedBox(width: 16),
                        const Icon(Icons.thumb_down, size: 18, color: Colors.redAccent),
                        const SizedBox(width: 4),
                        Text('${item.dislikeCount}'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Your location: ${_viewController.userLocation.latitude.toStringAsFixed(6)}, ${_viewController.userLocation.longitude.toStringAsFixed(6)}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Place location: ${item.latitude.toStringAsFixed(6)}, ${item.longitude.toStringAsFixed(6)}',
                    ),
                    const SizedBox(height: 4),
                    Text('Distance: ${distanceMeter}m'),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _openDirections(item),
                            icon: const Icon(Icons.directions),
                            label: const Text('Chỉ đường'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final submitted = await _openReviewForm(item);
                              if (!submitted) return;
                              setModalState(() {
                                reviewsFuture =
                                    widget.locationRepository.getReviews(item.id);
                              });
                            },
                            icon: const Icon(Icons.rate_review_outlined),
                            label: const Text('Đánh giá'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Reviews',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder<List<LocationReview>>(
                      future: reviewsFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          );
                        }

                        if (snapshot.hasError) {
                          return const Text('Cannot load reviews.');
                        }

                        final reviews = snapshot.data ?? const [];
                        if (reviews.isEmpty) {
                          return const Text('No reviews yet.');
                        }

                        return Column(
                          children: reviews
                              .map(
                                (review) => ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(
                                    review.sentiment.toUpperCase() == 'GOOD'
                                        ? Icons.thumb_up
                                        : Icons.thumb_down,
                                    color: review.sentiment.toUpperCase() == 'GOOD'
                                        ? Colors.green
                                        : Colors.redAccent,
                                  ),
                                  title: Text(
                                    review.comment.isEmpty
                                        ? '(No comment)'
                                        : review.comment,
                                  ),
                                  subtitle: Text(
                                    review.createdAt == null
                                        ? review.sentiment
                                        : '${review.sentiment} • ${review.createdAt!.toLocal()}',
                                  ),
                                ),
                              )
                              .toList(growable: false),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<bool> _openReviewForm(LocationItem item) async {
    final commentController = TextEditingController();
    String sentiment = 'GOOD';
    bool submitting = false;
    bool saved = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) => Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Đánh giá địa điểm',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'GOOD', icon: Icon(Icons.thumb_up), label: Text('Like')),
                    ButtonSegment(value: 'BAD', icon: Icon(Icons.thumb_down), label: Text('Dislike')),
                  ],
                  selected: {sentiment},
                  onSelectionChanged: (value) {
                    setModalState(() {
                      sentiment = value.first;
                    });
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: commentController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Comment...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: submitting
                        ? null
                        : () async {
                            final navigator = Navigator.of(context);
                            final messenger = ScaffoldMessenger.of(context);
                            setModalState(() => submitting = true);
                            try {
                              await widget.locationRepository.createReview(
                                locationId: item.id,
                                sentiment: sentiment,
                                comment: commentController.text.trim(),
                              );
                              saved = true;
                              if (!context.mounted) return;
                              navigator.pop();
                            } catch (_) {
                              setModalState(() => submitting = false);
                              if (!context.mounted) return;
                              messenger.showSnackBar(
                                const SnackBar(content: Text('Gửi đánh giá thất bại.')),
                              );
                            }
                          },
                    child: submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Submit'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    commentController.dispose();
    return saved;
  }

  Future<void> _openFilters() async {
    if (_viewController.selectedParentCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Category is loading. Please try again.')),
      );
      return;
    }

    final result = await showModalBottomSheet<SearchFilters>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FilterPanel(
        initial: _viewController.filters,
        availableCategories: _viewController.childCategories,
      ),
    );

    if (result == null) return;
    await _viewController.applyFilters(
      filters: result,
      bounds: _mapController.camera.visibleBounds,
      zoom: _mapController.camera.zoom,
    );
  }

  Future<void> _logout() async {
    await widget.authController.logout();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder:
            (_) => LoginRegisterScreen(
              authController: widget.authController,
              locationRepository: widget.locationRepository,
              locationService: widget.locationService,
              clusterService: widget.clusterService,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nearby = [..._viewController.locations]
      ..sort(
        (a, b) => _distance
            .as(LengthUnit.Meter, _viewController.userLocation, a.latLng)
            .compareTo(
              _distance.as(LengthUnit.Meter, _viewController.userLocation, b.latLng),
            ),
      );

    return Scaffold(
      bottomNavigationBar: _ParentCategoryBar(
        isLoading: _viewController.isCategoryLoading,
        categories: _viewController.parentCategories,
        selectedCategory: _viewController.selectedParentCategory,
        onSelect: (parent) async {
          if (parent == _viewController.selectedParentCategory) return;
          await _viewController.selectParentCategory(
            parentCategory: parent,
            bounds: _mapController.camera.visibleBounds,
            zoom: _mapController.camera.zoom,
          );
        },
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _viewController.userLocation,
              initialZoom: 14,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onMapReady: () {
                _viewController.onMapReady(
                  bounds: _mapController.camera.visibleBounds,
                  zoom: _mapController.camera.zoom,
                );
              },
              onMapEvent: (_) {
                _viewController.onViewportChanged(
                  bounds: _mapController.camera.visibleBounds,
                  zoom: _mapController.camera.zoom,
                );
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.hnag.mobileapp',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _viewController.userLocation,
                    width: 24,
                    height: 24,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 2)),
                      ),
                    ),
                  ),
                  ..._viewController.clusters.map((cluster) {
                    if (cluster.isCluster) {
                      return Marker(
                        point: cluster.center,
                        width: 48,
                        height: 48,
                        child: GestureDetector(
                          onTap: () => _mapController.move(cluster.center, _mapController.camera.zoom + 2),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFF58CC02),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                            ),
                            child: Text(
                              '${cluster.count}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    final item = cluster.items.first;
                    return Marker(
                      point: cluster.center,
                      width: 20,
                      height: 20,
                      child: GestureDetector(
                        onTap: () => _openLocationDetails(item),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: _locationImage(
                            item,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.white,
                    child: IconButton(
                      onPressed: _logout,
                      icon: const Icon(Icons.person, color: Colors.black87),
                    ),
                  ),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          onPressed: _openFilters,
                          icon: const Icon(Icons.filter_list, color: Colors.black87),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white,
                        child: IconButton(
                          onPressed: () async {
                            await _focusUserLocation(strict: true);
                          },
                          icon: const Icon(Icons.my_location, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_viewController.isLoading)
            const Positioned(
              top: 90,
              right: 16,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            ),
          DraggableScrollableSheet(
            initialChildSize: 0.18,
            minChildSize: 0.12,
            maxChildSize: 0.92,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)],
                ),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      height: 50,
                      alignment: Alignment.center,
                      child: Container(
                        width: 54,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                    ),
                    const Text(
                      'Nearby places',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: nearby.length,
                        itemBuilder: (context, index) {
                          final item = nearby[index];
                          final meter = _distance
                              .as(LengthUnit.Meter, _viewController.userLocation, item.latLng)
                              .round();
                          return ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                width: 40,
                                height: 40,
                                child: _locationImage(
                                  item,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            title: Text(item.name),
                            subtitle: Text(
                              '${item.category} • ${item.priceMinVnd} - ${item.priceMaxVnd} VND • ${meter}m',
                            ),
                            trailing: const Icon(Icons.info_outline),
                            onTap: () => _openLocationDetails(item),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _locationImage(
    LocationItem item, {
    BoxFit fit = BoxFit.cover,
  }) {
    final thumbnail = (item.thumbnail ?? '').trim();
    if (thumbnail.isNotEmpty) {
      return Image.network(
        thumbnail,
        fit: fit,
        errorBuilder: (_, __, ___) => Image.asset(
          _fallbackIconAssetForLocation(item),
          fit: fit,
        ),
      );
    }
    return Image.asset(
      _fallbackIconAssetForLocation(item),
      fit: fit,
    );
  }

  String _fallbackIconAssetForLocation(LocationItem item) {
    final parent = _parentCategoryFromRaw(item.category);
    return 'icon/$parent.png';
  }

  String _parentCategoryFromRaw(String rawCategory) {
    final value = rawCategory.toLowerCase().trim();
    if (value.contains('shopping')) return 'shopping';
    if (value.contains('spa')) return 'spa';
    if (value.contains('chill')) return 'chill';
    if (value.contains('drink') ||
        value.contains('ca_phe') ||
        value.contains('cafe')) {
      return 'drink';
    }
    return 'food';
  }
}

class _ParentCategoryBar extends StatelessWidget {
  const _ParentCategoryBar({
    required this.isLoading,
    required this.categories,
    required this.selectedCategory,
    required this.onSelect,
  });

  final bool isLoading;
  final List<String> categories;
  final String? selectedCategory;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      if (isLoading) {
        return const SizedBox(
          height: 56,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }
      return const SizedBox(
        height: 56,
        child: Center(child: Text('No categories')),
      );
    }

    final selectedIndex = _resolveSelectedIndex();
    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) => onSelect(categories[index]),
      destinations: categories
          .map(
            (category) => NavigationDestination(
              icon: Icon(_categoryIcon(category, selected: false)),
              selectedIcon: Icon(_categoryIcon(category, selected: true)),
              label: _displayName(category),
            ),
          )
          .toList(growable: false),
    );
  }

  int _resolveSelectedIndex() {
    if (selectedCategory == null) return 0;
    final found = categories.indexOf(selectedCategory!);
    return found < 0 ? 0 : found;
  }

  String _displayName(String raw) {
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }

  IconData _categoryIcon(String raw, {required bool selected}) {
    final value = raw.toLowerCase();
    if (value == 'food') return selected ? Icons.restaurant : Icons.restaurant_outlined;
    if (value == 'drink') return selected ? Icons.local_cafe : Icons.local_cafe_outlined;
    if (value == 'shopping') return selected ? Icons.shopping_bag : Icons.shopping_bag_outlined;
    if (value == 'spa') return selected ? Icons.spa : Icons.spa_outlined;
    if (value == 'chill') return selected ? Icons.nightlife : Icons.nightlife_outlined;
    if (value == 'hotel') return selected ? Icons.hotel : Icons.hotel_outlined;
    return selected ? Icons.category : Icons.category_outlined;
  }
}
