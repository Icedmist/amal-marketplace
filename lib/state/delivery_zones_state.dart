import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/brand.dart';

class DeliveryArea {
  const DeliveryArea({
    required this.id,
    required this.state,
    required this.areaName,
    required this.standardFee,
    required this.expressFee,
    this.isActive = true,
  });

  final String id;
  final String state;
  final String areaName;
  final double standardFee;
  final double expressFee;
  final bool isActive;

  bool get isFreeStandard => standardFee <= 0;

  Map<String, dynamic> toJson() => {
    'id': id,
    'state': state,
    'area_name': areaName,
    'standard_fee': standardFee,
    'express_fee': expressFee,
    'is_active': isActive,
  };

  factory DeliveryArea.fromJson(Map<String, dynamic> json) {
    return DeliveryArea(
      id: '${json['id'] ?? ''}',
      state: '${json['state'] ?? 'Adamawa'}',
      areaName: '${json['area_name'] ?? ''}',
      standardFee: (json['standard_fee'] as num?)?.toDouble() ?? 0,
      expressFee: (json['express_fee'] as num?)?.toDouble() ?? 0,
      isActive: json['is_active'] != false,
    );
  }
}

/// Manages location-based delivery areas & fees configured by admins,
/// automatically calculating shipping fees at checkout.
class DeliveryZonesState extends ChangeNotifier {
  DeliveryZonesState(this._prefs) {
    _load();
  }

  static const _storageKey = 'amal_delivery_areas_v1';

  static const List<DeliveryArea> defaultAreas = [
    DeliveryArea(
      id: 'zone-yola-north',
      state: 'Adamawa',
      areaName: 'Yola North',
      standardFee: 0,
      expressFee: 1000,
    ),
    DeliveryArea(
      id: 'zone-jimeta',
      state: 'Adamawa',
      areaName: 'Jimeta',
      standardFee: 0,
      expressFee: 1000,
    ),
    DeliveryArea(
      id: 'zone-girei',
      state: 'Adamawa',
      areaName: 'Girei',
      standardFee: 0,
      expressFee: 1000,
    ),
    DeliveryArea(
      id: 'zone-sangere-futy',
      state: 'Adamawa',
      areaName: 'Sangere FUTY',
      standardFee: 0,
      expressFee: 1000,
    ),
    DeliveryArea(
      id: 'zone-yola-south',
      state: 'Adamawa',
      areaName: 'Yola South',
      standardFee: 1500,
      expressFee: 3000,
    ),
    DeliveryArea(
      id: 'zone-mubi',
      state: 'Adamawa',
      areaName: 'Mubi',
      standardFee: 2500,
      expressFee: 4000,
    ),
    DeliveryArea(
      id: 'zone-abuja',
      state: 'FCT - Abuja',
      areaName: 'Abuja',
      standardFee: 4500,
      expressFee: 7500,
    ),
    DeliveryArea(
      id: 'zone-lagos',
      state: 'Lagos',
      areaName: 'Lagos',
      standardFee: 5000,
      expressFee: 8500,
    ),
  ];

  final SharedPreferences _prefs;
  List<DeliveryArea> _areas = List.of(defaultAreas);

  List<DeliveryArea> get areas => List.unmodifiable(_areas);

  List<DeliveryArea> get activeAreas =>
      _areas.where((a) => a.isActive).toList();

  List<DeliveryArea> areasForState(String state) {
    final target = state.trim().toLowerCase();
    return activeAreas
        .where((a) => a.state.trim().toLowerCase() == target)
        .toList();
  }

  void _load() {
    final raw = _prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      _areas = List.of(defaultAreas);
      return;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List && decoded.isNotEmpty) {
        _areas = decoded
            .whereType<Map>()
            .map((e) => DeliveryArea.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {
      _areas = List.of(defaultAreas);
    }
  }

  Future<void> _persist() async {
    await _prefs.setString(
      _storageKey,
      jsonEncode(_areas.map((a) => a.toJson()).toList()),
    );
  }

  Future<void> upsertArea(DeliveryArea area) async {
    final idx = _areas.indexWhere((a) => a.id == area.id);
    if (idx >= 0) {
      _areas[idx] = area;
    } else {
      _areas.add(area);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> deleteArea(String id) async {
    _areas.removeWhere((a) => a.id == id);
    await _persist();
    notifyListeners();
  }

  Future<void> resetDefaults() async {
    _areas = List.of(defaultAreas);
    await _persist();
    notifyListeners();
  }

  DeliveryArea? matchArea({required String state, required String city}) {
    final st = state.trim().toLowerCase();
    final ct = city.trim().toLowerCase();
    if (ct.isEmpty) return null;
    for (final area in activeAreas) {
      if (area.state.trim().toLowerCase() != st) continue;
      final name = area.areaName.trim().toLowerCase();
      if (ct == name || ct.contains(name) || name.contains(ct)) {
        return area;
      }
    }
    return null;
  }

  /// Calculates delivery fee using admin-configured location areas first, then
  /// falling back to AMAL's standard Adamawa / nationwide rates.
  double feeFor({
    required String method,
    required String state,
    required String city,
  }) {
    if (method == 'pickup') return 0;
    final matched = matchArea(state: state, city: city);
    if (matched != null) {
      return method == 'express' ? matched.expressFee : matched.standardFee;
    }
    return AmalBrand.deliveryFee(method: method, state: state, city: city);
  }
}
