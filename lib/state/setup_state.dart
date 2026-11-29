import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/brand.dart';

class SetupState extends ChangeNotifier {
  SetupState(this._prefs) {
    _load();
  }

  static const _kCompleted = 'amal_setup_completed_v1';
  static const _kRole = 'amal_setup_role_v1';
  static const _kState = 'amal_setup_state_v1';
  static const _kCity = 'amal_setup_city_v1';
  static const _kStreet = 'amal_setup_street_v1';
  static const _kDeliveryMethod = 'amal_setup_delivery_method_v1';
  static const _kOrderAlerts = 'amal_setup_order_alerts_v1';
  static const _kPromoAlerts = 'amal_setup_promo_alerts_v1';
  static const _kWhatsappAlerts = 'amal_setup_whatsapp_alerts_v1';

  final SharedPreferences _prefs;

  bool _completed = false;
  String _selectedRole = 'shopper';
  String _preferredState = 'Adamawa';
  String _preferredCity = '';
  String _preferredStreet = '';
  String _preferredDeliveryMethod = 'standard';
  bool _orderAlertsEnabled = true;
  bool _promoAlertsEnabled = true;
  bool _whatsappAlertsEnabled = true;

  bool get completed => _completed;
  String get selectedRole => _selectedRole;
  String get preferredState => _preferredState;
  String get preferredCity => _preferredCity;
  String get preferredStreet => _preferredStreet;
  String get preferredDeliveryMethod => _preferredDeliveryMethod;
  bool get orderAlertsEnabled => _orderAlertsEnabled;
  bool get promoAlertsEnabled => _promoAlertsEnabled;
  bool get whatsappAlertsEnabled => _whatsappAlertsEnabled;

  bool get isFreeDeliveryZone {
    return AmalBrand.deliveryFee(
          method: 'standard',
          state: _preferredState,
          city: _preferredCity,
        ) ==
        0;
  }

  double get estimatedStandardFee => AmalBrand.deliveryFee(
    method: 'standard',
    state: _preferredState,
    city: _preferredCity,
  );

  void _load() {
    _completed = _prefs.getBool(_kCompleted) ?? false;
    _selectedRole = _prefs.getString(_kRole) ?? 'shopper';
    final savedState = _prefs.getString(_kState);
    if (savedState != null && AmalBrand.nigerianStates.contains(savedState)) {
      _preferredState = savedState;
    }
    _preferredCity = _prefs.getString(_kCity) ?? '';
    _preferredStreet = _prefs.getString(_kStreet) ?? '';
    _preferredDeliveryMethod = _prefs.getString(_kDeliveryMethod) ?? 'standard';
    _orderAlertsEnabled = _prefs.getBool(_kOrderAlerts) ?? true;
    _promoAlertsEnabled = _prefs.getBool(_kPromoAlerts) ?? true;
    _whatsappAlertsEnabled = _prefs.getBool(_kWhatsappAlerts) ?? true;
  }

  Future<void> savePreferences({
    String? selectedRole,
    String? preferredState,
    String? preferredCity,
    String? preferredStreet,
    String? preferredDeliveryMethod,
    bool? orderAlertsEnabled,
    bool? promoAlertsEnabled,
    bool? whatsappAlertsEnabled,
    bool? completed,
  }) async {
    if (selectedRole != null) {
      _selectedRole = selectedRole;
      await _prefs.setString(_kRole, selectedRole);
    }
    if (preferredState != null &&
        AmalBrand.nigerianStates.contains(preferredState)) {
      _preferredState = preferredState;
      await _prefs.setString(_kState, preferredState);
    }
    if (preferredCity != null) {
      _preferredCity = preferredCity.trim();
      await _prefs.setString(_kCity, _preferredCity);
    }
    if (preferredStreet != null) {
      _preferredStreet = preferredStreet.trim();
      await _prefs.setString(_kStreet, _preferredStreet);
    }
    if (preferredDeliveryMethod != null) {
      _preferredDeliveryMethod = preferredDeliveryMethod;
      await _prefs.setString(_kDeliveryMethod, preferredDeliveryMethod);
    }
    if (orderAlertsEnabled != null) {
      _orderAlertsEnabled = orderAlertsEnabled;
      await _prefs.setBool(_kOrderAlerts, orderAlertsEnabled);
    }
    if (promoAlertsEnabled != null) {
      _promoAlertsEnabled = promoAlertsEnabled;
      await _prefs.setBool(_kPromoAlerts, promoAlertsEnabled);
    }
    if (whatsappAlertsEnabled != null) {
      _whatsappAlertsEnabled = whatsappAlertsEnabled;
      await _prefs.setBool(_kWhatsappAlerts, whatsappAlertsEnabled);
    }
    if (completed != null) {
      _completed = completed;
      await _prefs.setBool(_kCompleted, completed);
    }
    notifyListeners();
  }

  /// Syncs notification preferences and optional default delivery address to
  /// Supabase when the user is signed in. Non-fatal if offline or guest.
  Future<void> syncToSupabase({
    required SupabaseClient supabase,
    required String userId,
    String? fullName,
    String? phone,
  }) async {
    try {
      await supabase.from('notification_preferences').upsert({
        'user_id': userId,
        'email_opt_in': _orderAlertsEnabled || _promoAlertsEnabled,
        'whatsapp_opt_in': _whatsappAlertsEnabled,
        'new_product_alerts': _promoAlertsEnabled,
        'promotional_alerts': _promoAlertsEnabled,
      }, onConflict: 'user_id');
    } catch (_) {
      // Optional table sync — local prefs remain saved.
    }

    if (_preferredStreet.isNotEmpty && _preferredCity.isNotEmpty) {
      try {
        final existing = await supabase
            .from('addresses')
            .select('id')
            .eq('user_id', userId)
            .limit(1);
        if ((existing as List).isEmpty) {
          await supabase.from('addresses').insert({
            'user_id': userId,
            'full_name': (fullName ?? '').trim().isEmpty
                ? 'AMAL Shopper'
                : fullName!.trim(),
            'phone': (phone ?? '').trim(),
            'street': _preferredStreet,
            'city': _preferredCity,
            'state': _preferredState,
            'is_default': true,
          });
        }
      } catch (_) {
        // Non-fatal if address insert fails.
      }
    }
  }
}
