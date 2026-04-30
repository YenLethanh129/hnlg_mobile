import 'package:flutter/material.dart';

import '../../location/repositories/location_repository.dart';
import '../../location/services/location_cluster_service.dart';
import '../../location/services/location_service.dart';
import '../controllers/auth_controller.dart';
import 'auth_gate_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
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
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Hom nay an gi?',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => AuthGateScreen(
                      authController: authController,
                      locationRepository: locationRepository,
                      locationService: locationService,
                      clusterService: clusterService,
                    ),
                  ),
                );
              },
              child: const Text('Oke'),
            ),
          ],
        ),
      ),
    );
  }
}
