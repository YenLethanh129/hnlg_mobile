import 'package:flutter/material.dart';

import 'core/config/env_config.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/auth/views/welcome_screen.dart';
import 'features/location/repositories/location_repository.dart';
import 'features/location/services/location_cluster_service.dart';
import 'features/location/services/location_service.dart';

class HnagApp extends StatelessWidget {
  const HnagApp({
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
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: EnvConfig.appName,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF58CC02)),
        useMaterial3: true,
      ),
      home: WelcomeScreen(
        authController: authController,
        locationRepository: locationRepository,
        locationService: locationService,
        clusterService: clusterService,
      ),
    );
  }
}
