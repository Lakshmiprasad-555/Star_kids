import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? _user;
  bool _loading = false;
  String? _error;

  Map<String, dynamic>? get user => _user;
  bool get loading => _loading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;
  String get role => _user?['role'] ?? '';
  String get name => _user?['name'] ?? '';
  String get userId => _user?['_id'] ?? '';

  Future<void> tryAutoLogin() async {
    final p = await SharedPreferences.getInstance();
    final token = p.getString('token');
    if (token == null) return;
    final userData = p.getString('user');
    if (userData != null) {
      _user =
          Map<String, dynamic>.from(Map.from(Uri.splitQueryString(userData)));
    }
    // Refresh profile from server
    try {
      final res = await ApiService.getProfile();
      if (res['success'] == true) {
        _user = res['data'];
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<bool> login(String email, String password) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await ApiService.login(email, password);
      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>;
        final token = res['token'] ?? data['token'];
        if (token == null) {
          _error = 'Server error: no token received';
          _loading = false;
          notifyListeners();
          return false;
        }
        _user = data;
        final p = await SharedPreferences.getInstance();
        await p.setString('token', token as String);
        _loading = false;
        notifyListeners();
        return true;
      } else {
        _error = res['message'] ?? 'Login failed';
        _loading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Cannot connect to server. Check your internet.';
      _loading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    _user = null;
    final p = await SharedPreferences.getInstance();
    await p.clear();
    notifyListeners();
  }
}
