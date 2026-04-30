import 'package:flutter/material.dart';

import '../../location/repositories/location_repository.dart';
import '../../location/services/location_cluster_service.dart';
import '../../location/services/location_service.dart';
import '../../location/views/main_map_screen.dart';
import '../controllers/auth_controller.dart';
import 'login_register_screen.dart';

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({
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
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  bool _didCheck = false;
  bool _didNavigate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didCheck) return;
    _didCheck = true;
    widget.authController.checkSession().then((_) => _navigateByStatus());
  }

  void _navigateByStatus() {
    if (!mounted || _didNavigate) return;
    _didNavigate = true;

    final Widget destination =
        widget.authController.isAuthenticated
            ? MainMapScreen(
              authController: widget.authController,
              locationRepository: widget.locationRepository,
              locationService: widget.locationService,
              clusterService: widget.clusterService,
            )
            : LoginRegisterScreen(
              authController: widget.authController,
              locationRepository: widget.locationRepository,
              locationService: widget.locationService,
              clusterService: widget.clusterService,
            );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
