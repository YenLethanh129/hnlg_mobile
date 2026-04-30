import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/location/repositories/location_repository.dart';
import 'features/location/services/location_cluster_service.dart';
import 'features/location/services/location_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EnvConfig.load();

  final tokenStorage = SharedPrefsTokenStorage();
  final authApiClient = ApiClient(baseUrl: EnvConfig.apiBaseUrl);

  final authController = AuthController(
    authRepository: ApiAuthRepository(authApiClient.dio),
    tokenStorage: tokenStorage,
  );
  authApiClient
    ..setTokenProvider(() => authController.token)
    ..setShouldAttachToken(
      (options) => options.path == '/api/auth/healthy',
    );
  final locationApiClient = ApiClient(
    baseUrl: EnvConfig.apiBaseUrl,
    tokenProvider: () => authController.token,
    shouldAttachToken: (options) {
      final path = options.path;
      final method = options.method.toUpperCase();
      if (method == 'POST' && path.contains('/reviews')) {
        return true;
      }
      if (method == 'POST' && path == '/api/locations') {
        return true;
      }
      if (method == 'POST' && path.contains('/complaints')) {
        return true;
      }
      return false;
    },
  );

  runApp(
    HnagApp(
      authController: authController,
      locationRepository: ApiLocationRepository(locationApiClient.dio),
      locationService: GeolocatorDeviceLocationService(),
      clusterService: GridLocationClusterService(),
    ),
  );
}
