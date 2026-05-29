import 'package:flutter/material.dart';

class FavoritesRepository extends ChangeNotifier {
  // In a real app, this would persist to SQLite or SharedPreferences
  final Set<String> _favoriteIds = {};

  bool isFavorite(String serviceId) => _favoriteIds.contains(serviceId);

  void toggleFavorite(String serviceId) {
    if (_favoriteIds.contains(serviceId)) {
      _favoriteIds.remove(serviceId);
    } else {
      _favoriteIds.add(serviceId);
    }
    notifyListeners();
  }

  List<String> get favoriteIds => _favoriteIds.toList();
}
