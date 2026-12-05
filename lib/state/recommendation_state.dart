import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/product.dart';

/// Tracks customer searches, product views, and purchases to power
/// personalized "Recommended for you" product rankings.
class RecommendationState extends ChangeNotifier {
  RecommendationState(this._prefs) {
    _load();
  }

  static const _storageKey = 'amal_recommendation_signals_v1';

  final SharedPreferences _prefs;

  final List<String> _recentSearches = [];
  final List<String> _recentProductIds = [];
  final Map<String, int> _categoryScores = {};
  final Map<String, int> _brandScores = {};

  List<String> get recentSearches => List.unmodifiable(_recentSearches);
  List<String> get recentProductIds => List.unmodifiable(_recentProductIds);
  bool get hasSignals =>
      _recentSearches.isNotEmpty ||
      _categoryScores.isNotEmpty ||
      _brandScores.isNotEmpty;

  void _load() {
    final raw = _prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return;
      final searches = map['searches'];
      if (searches is List) {
        _recentSearches
          ..clear()
          ..addAll(searches.map((e) => '$e').where((s) => s.isNotEmpty));
      }
      final viewed = map['viewed'];
      if (viewed is List) {
        _recentProductIds
          ..clear()
          ..addAll(viewed.map((e) => '$e').where((s) => s.isNotEmpty));
      }
      final cats = map['categories'];
      if (cats is Map) {
        cats.forEach((k, v) {
          final score = (v as num?)?.toInt() ?? 0;
          if (score > 0) _categoryScores['$k'] = score;
        });
      }
      final brands = map['brands'];
      if (brands is Map) {
        brands.forEach((k, v) {
          final score = (v as num?)?.toInt() ?? 0;
          if (score > 0) _brandScores['$k'] = score;
        });
      }
    } catch (_) {
      // Ignore corrupt local signal payload.
    }
  }

  Future<void> _persist() async {
    await _prefs.setString(
      _storageKey,
      jsonEncode({
        'searches': _recentSearches,
        'viewed': _recentProductIds,
        'categories': _categoryScores,
        'brands': _brandScores,
      }),
    );
  }

  Future<void> recordSearch(String query) async {
    final clean = query.trim().toLowerCase();
    if (clean.length < 2) return;
    _recentSearches.remove(clean);
    _recentSearches.insert(0, clean);
    if (_recentSearches.length > 15) {
      _recentSearches.removeRange(15, _recentSearches.length);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> recordView(
    Product product, {
    SupabaseClient? supabase,
    String? userId,
  }) async {
    _recentProductIds.remove(product.id);
    _recentProductIds.insert(0, product.id);
    if (_recentProductIds.length > 25) {
      _recentProductIds.removeRange(25, _recentProductIds.length);
    }
    if (product.categoryId != null && product.categoryId!.isNotEmpty) {
      _categoryScores[product.categoryId!] =
          (_categoryScores[product.categoryId!] ?? 0) + 2;
    }
    final brand = (product.brand ?? '').trim().toLowerCase();
    if (brand.isNotEmpty) {
      _brandScores[brand] = (_brandScores[brand] ?? 0) + 2;
    }
    await _persist();
    notifyListeners();

    if (supabase != null && userId != null) {
      try {
        await supabase.from('recently_viewed').upsert({
          'user_id': userId,
          'product_id': product.id,
          'viewed_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id,product_id');
      } catch (_) {
        // Non-fatal sync.
      }
    }
  }

  Future<void> recordPurchase(Iterable<Product> products) async {
    for (final p in products) {
      if (p.categoryId != null && p.categoryId!.isNotEmpty) {
        _categoryScores[p.categoryId!] =
            (_categoryScores[p.categoryId!] ?? 0) + 5;
      }
      final brand = (p.brand ?? '').trim().toLowerCase();
      if (brand.isNotEmpty) {
        _brandScores[brand] = (_brandScores[brand] ?? 0) + 4;
      }
    }
    await _persist();
    notifyListeners();
  }

  /// Scores and ranks catalog products using recorded user intent signals
  /// (category affinity, brand affinity, recent searches, and product quality).
  List<Product> rankRecommendations(
    List<Product> catalog, {
    String? excludeProductId,
    int limit = 12,
  }) {
    final candidates = catalog
        .where((p) => p.inStock && p.id != excludeProductId)
        .toList();
    if (candidates.isEmpty) return const [];

    final scored = candidates.map((p) {
      double score = 0;

      // Category affinity
      if (p.categoryId != null) {
        score += (_categoryScores[p.categoryId!] ?? 0) * 6.0;
      }

      // Brand affinity
      final brand = (p.brand ?? '').trim().toLowerCase();
      if (brand.isNotEmpty) {
        score += (_brandScores[brand] ?? 0) * 4.0;
      }

      // Search keyword match
      final haystack =
          '${p.name} ${p.brand ?? ''} ${p.description ?? ''}'.toLowerCase();
      for (var i = 0; i < _recentSearches.length; i++) {
        final term = _recentSearches[i];
        final recencyWeight = (15 - i).clamp(1, 15);
        if (haystack.contains(term)) {
          score += recencyWeight * 3.0;
        } else {
          for (final word in term.split(RegExp(r'\s+'))) {
            if (word.length >= 3 && haystack.contains(word)) {
              score += recencyWeight * 1.2;
            }
          }
        }
      }

      // Slightly de-prioritise the very last item already viewed so we surface fresh picks
      if (_recentProductIds.isNotEmpty && _recentProductIds.first == p.id) {
        score -= 5;
      }

      // Quality & popularity baseline
      score += p.rating * 2.0;
      score += (p.soldCount.clamp(0, 50)) * 0.25;
      if (p.isFeatured) score += 2.0;
      if (p.hasDiscount) score += 1.5;

      return (product: p, score: score);
    }).toList();

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(limit).map((e) => e.product).toList();
  }
}
