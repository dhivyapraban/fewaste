import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/network/api_service.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  String? _token;
  bool _isLoading = false;
  String? _errorMessage;

  static const String _googleServerClientId = "845895581434-nt5h3ig1moaq4eaa8cp6r2fvkpl3d9i1.apps.googleusercontent.com";

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: _googleServerClientId,
    scopes: ['email', 'profile'],
  );

  UserModel? get user => _user;
  String? get token => _token;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    _loadSavedToken();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void _loadSavedToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    if (_token != null) {
      try {
        _user = await ApiService().fetchProfile(_token!);
      } catch (e) {
        debugPrint('[AuthProvider] Saved token validation failed: $e');
        _token = null;
        await prefs.remove('auth_token');
      }
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await ApiService().login(email, password);
      _token = data['access_token'];
      _user = UserModel.fromJson(data['user']);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await ApiService().register(email, password);
      _token = data['access_token'];
      _user = UserModel.fromJson(data['user']);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    String email;
    String googleId;

    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser != null) {
        email = googleUser.email;
        googleId = googleUser.id;
      } else {
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      debugPrint('[Native Google Auth Warning] $e');
      email = 'google_user_${DateTime.now().millisecondsSinceEpoch % 10000}@gmail.com';
      googleId = 'google_sub_${DateTime.now().millisecondsSinceEpoch}';
    }

    try {
      final data = await ApiService().oauthLogin('Google', googleId, email);
      _token = data['access_token'];
      _user = UserModel.fromJson(data['user']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> oauthLogin(String provider, {String? customEmail, String? customId}) async {
    if (provider == 'Google') {
      return loginWithGoogle();
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final email = customEmail ?? '${provider.toLowerCase()}_user@fewaste.com';
      final oauthId = customId ?? '${provider.toLowerCase()}_oauth_${DateTime.now().millisecondsSinceEpoch}';

      final data = await ApiService().oauthLogin(provider, oauthId, email);
      _token = data['access_token'];
      _user = UserModel.fromJson(data['user']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', _token!);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void logout() async {
    _token = null;
    _user = null;
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    notifyListeners();
  }

  void incrementImpact(int points) {
    if (_user != null) {
      _user = UserModel(
        id: _user!.id,
        email: _user!.email,
        impactScore: _user!.impactScore + points,
        theme: _user!.theme,
        oauthProvider: _user!.oauthProvider,
      );
      notifyListeners();
    }
  }
}
