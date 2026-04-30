import 'package:flutter/material.dart';

import '../../location/repositories/location_repository.dart';
import '../../location/services/location_cluster_service.dart';
import '../../location/services/location_service.dart';
import '../../location/views/main_map_screen.dart';
import '../controllers/auth_controller.dart';

class LoginRegisterScreen extends StatefulWidget {
  const LoginRegisterScreen({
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
  State<LoginRegisterScreen> createState() => _LoginRegisterScreenState();
}

class _LoginRegisterScreenState extends State<LoginRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _registerMode = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final phone = _phoneController.text.trim();
    final password = _passwordController.text;

    final ok =
        _registerMode
            ? await widget.authController.register(
              phoneNumber: phone,
              password: password,
            )
            : await widget.authController.login(
              phoneNumber: phone,
              password: password,
            );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder:
              (_) => MainMapScreen(
                authController: widget.authController,
                locationRepository: widget.locationRepository,
                locationService: widget.locationService,
                clusterService: widget.clusterService,
              ),
        ),
      );
      return;
    }

    final message = widget.authController.errorMessage ?? 'Authentication error';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.authController,
      builder: (context, _) {
        final submitting = widget.authController.status == AuthStatus.submitting;
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _registerMode ? 'Create account' : 'Login',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone number',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final raw = value?.trim() ?? '';
                            if (raw.length < 9 || raw.length > 15) {
                              return 'Phone number must be 9-15 digits';
                            }
                            if (RegExp(r'^\d+$').hasMatch(raw) == false) {
                              return 'Phone number can contain digits only';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Password',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final raw = value ?? '';
                            if (raw.length < 6 || raw.length > 100) {
                              return 'Password must be 6-100 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: submitting ? null : _submit,
                            child:
                                submitting
                                    ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                    : Text(_registerMode ? 'Register' : 'Login'),
                          ),
                        ),
                        TextButton(
                          onPressed:
                              submitting
                                  ? null
                                  : () => setState(() => _registerMode = !_registerMode),
                          child: Text(
                            _registerMode
                                ? 'Already have an account? Login'
                                : 'No account? Register',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
