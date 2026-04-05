import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/user_service.dart';

class WishlistProvider extends ChangeNotifier {
  final UserService _service = UserService();
  final Set<String> _ids = <String>{};

  bool _loading = false;
  bool _loaded = false;

  bool get isLoading => _loading;

  bool isWishlisted(String productId) => _ids.contains(productId);

  Future<void> ensureLoaded() async {
    if (_loaded || _loading) return;
    await refresh();
  }

  Future<void> refresh() async {
    _loading = true;
    notifyListeners();
    try {
      final items = await _service.getWishlist();
      _ids
        ..clear()
        ..addAll(items.map((e) => e.id));
      _loaded = true;
    } catch (_) {
      // Keep local state unchanged when request fails.
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> toggle(Product product) async {
    final id = product.id;
    final current = _ids.contains(id);

    // Optimistic local toggle for snappy UI.
    if (current) {
      _ids.remove(id);
    } else {
      _ids.add(id);
    }
    notifyListeners();

    try {
      if (current) {
        await _service.removeWishlist(id);
      } else {
        await _service.addWishlist(id);
      }
      _loaded = true;
    } catch (_) {
      // Roll back local toggle on failure.
      if (current) {
        _ids.add(id);
      } else {
        _ids.remove(id);
      }
      notifyListeners();
      rethrow;
    }
  }

  void clear() {
    _ids.clear();
    _loaded = false;
    notifyListeners();
  }
}
