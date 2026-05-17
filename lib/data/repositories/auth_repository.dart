import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../../services/api_client.dart';
import '../../core/config/api_config.dart';

class AuthRepository extends ChangeNotifier {
  static const String authTokenPreferenceKey = 'auth_token';
  static const String userIdPreferenceKey = 'user_id';
  static const String userNamePreferenceKey = 'user_name';
  static const String userEmailPreferenceKey = 'user_email';
  static const String userPhonePreferenceKey = 'user_phone';
  static const String userRolePreferenceKey = 'user_role';
  static const String userCreatedAtPreferenceKey = 'user_created_at';

  UserModel? _user;
  bool _isLoading = false;
  final ApiClient _apiClient;

  AuthRepository([ApiClient? apiClient]) : _apiClient = apiClient ?? ApiClient();

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.role == 'admin';
  bool get isVendor => _user?.role == 'owner' || _user?.role == 'vendor';

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await _apiClient.dio.post(
        ApiConfig.login,
        data: {
          'username': email,
          'password': password,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final token = res.data['access_token']?.toString();
      final userData = Map<String, dynamic>.from(res.data['user'] ?? const {});
      if (token == null || token.isEmpty || userData.isEmpty) {
        return false;
      }
      _user = UserModel.fromJson(userData);
      await _persistSession(token, _user!);
      return true;
    } catch (e) {
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register(Map<String, dynamic> data) async {
    _isLoading = true;
    notifyListeners();
    try {
      final normalizedData = Map<String, dynamic>.from(data);
      if (normalizedData['role'] == 'vendor') {
        normalizedData['role'] = 'owner';
      }
      final res = await _apiClient.dio.post(
        ApiConfig.register,
        data: normalizedData,
      );
      _user = UserModel.fromJson(Map<String, dynamic>.from(res.data));
      return await login(
        normalizedData['email'].toString(),
        normalizedData['password'].toString(),
      );
    } catch (_) {
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(authTokenPreferenceKey);
    await prefs.remove(userIdPreferenceKey);
    await prefs.remove(userNamePreferenceKey);
    await prefs.remove(userEmailPreferenceKey);
    await prefs.remove(userPhonePreferenceKey);
    await prefs.remove(userRolePreferenceKey);
    await prefs.remove(userCreatedAtPreferenceKey);
    _user = null;
    notifyListeners();
  }

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(authTokenPreferenceKey);
    if (token != null && token.isNotEmpty) {
      _user = UserModel(
        id: prefs.getString(userIdPreferenceKey) ?? 'user_local',
        name: prefs.getString(userNamePreferenceKey) ?? 'User',
        email: prefs.getString(userEmailPreferenceKey) ?? '',
        phone: prefs.getString(userPhonePreferenceKey) ?? '',
        role: prefs.getString(userRolePreferenceKey) ?? 'user',
        createdAt: DateTime.tryParse(
              prefs.getString(userCreatedAtPreferenceKey) ?? '',
            ) ??
            DateTime.now(),
      );
      notifyListeners();
    }
  }

  Future<void> _persistSession(String token, UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(authTokenPreferenceKey, token);
    await prefs.setString(userIdPreferenceKey, user.id);
    await prefs.setString(userNamePreferenceKey, user.name);
    await prefs.setString(userEmailPreferenceKey, user.email);
    await prefs.setString(userPhonePreferenceKey, user.phone);
    await prefs.setString(userRolePreferenceKey, user.role);
    await prefs.setString(
      userCreatedAtPreferenceKey,
      user.createdAt.toIso8601String(),
    );
  }
}
