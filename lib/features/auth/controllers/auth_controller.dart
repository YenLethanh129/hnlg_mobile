import 'package:flutter/foundation.dart';

import '../../../core/storage/token_storage.dart';
import '../../../core/utils/jwt_utils.dart';
import '../repositories/auth_repository.dart';

enum AuthStatus {
  initial,
  checkingSession,
  authenticated,
  unauthenticated,
  submitting,
}

class AuthController extends ChangeNotifier {
  AuthController({
    required AuthRepository authRepository,
    required TokenStorage tokenStorage,
  })  : _authRepository = authRepository,
        _tokenStorage = tokenStorage;

  final AuthRepository _authRepository;
  final TokenStorage _tokenStorage;

  AuthStatus _status = AuthStatus.initial;
  String? _token;
  String? _errorMessage;

  AuthStatus get status => _status;
  String? get token => _token;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  Future<void> checkSession() async {
    _status = AuthStatus.checkingSession;
    _errorMessage = null;
    notifyListeners();

    final savedToken = await _tokenStorage.readToken();
    if (savedToken == null || savedToken.isEmpty || JwtUtils.isExpired(savedToken)) {
      await _tokenStorage.clearToken();
      _token = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    _token = savedToken;
    final healthy = await ensureTokenHealthy();
    if (!healthy) {
      return;
    }
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  Future<bool> login({
    required String phoneNumber,
    required String password,
  }) async {
    _status = AuthStatus.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      final session = await _authRepository.login(
        phoneNumber: phoneNumber,
        password: password,
      );

      _token = session.accessToken;
      await _tokenStorage.writeToken(session.accessToken);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on AuthException catch (error) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String phoneNumber,
    required String password,
  }) async {
    _status = AuthStatus.submitting;
    _errorMessage = null;
    notifyListeners();

    try {
      final session = await _authRepository.register(
        phoneNumber: phoneNumber,
        password: password,
      );

      _token = session.accessToken;
      await _tokenStorage.writeToken(session.accessToken);
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } on AuthException catch (error) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearToken();
    _token = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> ensureTokenHealthy() async {
    if (_token == null || _token!.isEmpty) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }

    try {
      final ok = await _authRepository.checkTokenHealthy();
      if (!ok) {
        await logout();
        return false;
      }
      if (_status != AuthStatus.authenticated) {
        _status = AuthStatus.authenticated;
        notifyListeners();
      }
      return true;
    } on AuthException {
      await logout();
      return false;
    }
  }
}
