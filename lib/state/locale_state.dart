import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AmalLanguage {
  en('en', 'English', 'English'),
  ha('ha', 'Hausa', 'Hausa'),
  yo('yo', 'Yoruba', 'Yorùbá'),
  ig('ig', 'Igbo', 'Igbo');

  const AmalLanguage(this.code, this.englishName, this.nativeName);

  final String code;
  final String englishName;
  final String nativeName;

  static AmalLanguage fromCode(String? code) {
    return AmalLanguage.values.firstWhere(
      (l) => l.code == code,
      orElse: () => AmalLanguage.en,
    );
  }
}

class LocaleState extends ChangeNotifier {
  LocaleState(this._prefs)
    : _language = AmalLanguage.fromCode(_prefs.getString(_key));

  static const _key = 'amal_language_v1';

  final SharedPreferences _prefs;
  AmalLanguage _language;

  AmalLanguage get language => _language;

  Future<void> setLanguage(AmalLanguage next) async {
    if (_language == next) return;
    _language = next;
    await _prefs.setString(_key, next.code);
    notifyListeners();
  }

  String t(String key) => AppStrings.lookup(_language, key);
}

class AppStrings {
  AppStrings._();

  static const Map<String, Map<AmalLanguage, String>> _values = {
    'home': {
      AmalLanguage.en: 'Home',
      AmalLanguage.ha: 'Gida',
      AmalLanguage.yo: 'Ilé',
      AmalLanguage.ig: 'Ụlọ',
    },
    'shop': {
      AmalLanguage.en: 'Shop',
      AmalLanguage.ha: 'Kasuwa',
      AmalLanguage.yo: 'Ìtajà',
      AmalLanguage.ig: 'Ahịa',
    },
    'wishlist': {
      AmalLanguage.en: 'Wishlist',
      AmalLanguage.ha: 'Abubuwan so',
      AmalLanguage.yo: 'Àfẹ́',
      AmalLanguage.ig: 'Ọchịchọ',
    },
    'cart': {
      AmalLanguage.en: 'Cart',
      AmalLanguage.ha: 'Kwando',
      AmalLanguage.yo: 'Agbọ̀n',
      AmalLanguage.ig: 'Nkata',
    },
    'account': {
      AmalLanguage.en: 'Account',
      AmalLanguage.ha: 'Asusu',
      AmalLanguage.yo: 'Àkọọ́lẹ̀',
      AmalLanguage.ig: 'Akaụntụ',
    },
    'hero_title': {
      AmalLanguage.en: 'Shop smart in Jimeta & beyond',
      AmalLanguage.ha: 'Sayayya mai sauƙi a Jimeta da ko ina',
      AmalLanguage.yo: 'Ra ọjà ní irọ̀rùn ní Jimeta àti gbogbo Nàìjíríà',
      AmalLanguage.ig: 'Zụọ ahịa nke ọma na Jimeta na Naịjirịa niile',
    },
    'free_delivery_zones': {
      AmalLanguage.en: 'Delivery zones',
      AmalLanguage.ha: 'Yankunan isarwa',
      AmalLanguage.yo: 'Àgbègbè ìfijiṣẹ́',
      AmalLanguage.ig: 'Ebe nnyefe',
    },
    'camera_search': {
      AmalLanguage.en: 'Photo search',
      AmalLanguage.ha: 'Neman hoto',
      AmalLanguage.yo: 'Àwárí fọ́tò',
      AmalLanguage.ig: 'Chọọ site na foto',
    },
    'recommended_for_you': {
      AmalLanguage.en: 'Recommended for you',
      AmalLanguage.ha: 'An zaɓa maka',
      AmalLanguage.yo: 'Àwọn ohun tó yẹ fún ọ',
      AmalLanguage.ig: 'A họpụtara maka gị',
    },
    'flash_deals': {
      AmalLanguage.en: 'Flash deals',
      AmalLanguage.ha: 'Rangwame na gaggawa',
      AmalLanguage.yo: 'Ìdínwó kíákíá',
      AmalLanguage.ig: 'Mbelata ọsọ ọsọ',
    },
    'featured': {
      AmalLanguage.en: 'Featured',
      AmalLanguage.ha: 'Fitattu',
      AmalLanguage.yo: 'Àṣàyàn',
      AmalLanguage.ig: 'Ndị pụtara ìhè',
    },
    'new_arrivals': {
      AmalLanguage.en: 'New arrivals',
      AmalLanguage.ha: 'Sababbin kaya',
      AmalLanguage.yo: 'Ọjà tuntun',
      AmalLanguage.ig: 'Ngwaahịa ọhụrụ',
    },
    'search_hint': {
      AmalLanguage.en: 'Search products, brands...',
      AmalLanguage.ha: 'Nemo kaya ko alama...',
      AmalLanguage.yo: 'Wá ọjà tàbí orúkọ...',
      AmalLanguage.ig: 'Chọọ ngwaahịa...',
    },
    'add_to_cart': {
      AmalLanguage.en: 'Add to cart',
      AmalLanguage.ha: 'Saka a kwando',
      AmalLanguage.yo: 'Fi sínú agbọ̀n',
      AmalLanguage.ig: 'Tinye na nkata',
    },
    'color': {
      AmalLanguage.en: 'Color',
      AmalLanguage.ha: 'Launi',
      AmalLanguage.yo: 'Àwọ̀',
      AmalLanguage.ig: 'Agba',
    },
    'size': {
      AmalLanguage.en: 'Size',
      AmalLanguage.ha: 'Girma',
      AmalLanguage.yo: 'Ìwọ̀n',
      AmalLanguage.ig: 'Nha',
    },
    'quantity': {
      AmalLanguage.en: 'Quantity',
      AmalLanguage.ha: 'Adadi',
      AmalLanguage.yo: 'Iye',
      AmalLanguage.ig: 'Ọnụọgụgụ',
    },
    'description': {
      AmalLanguage.en: 'Description',
      AmalLanguage.ha: 'Bayani',
      AmalLanguage.yo: 'Àpèjúwe',
      AmalLanguage.ig: 'Nkọwa',
    },
    'share': {
      AmalLanguage.en: 'Share',
      AmalLanguage.ha: 'Raba',
      AmalLanguage.yo: 'Pín',
      AmalLanguage.ig: 'Kesaa',
    },
    'language': {
      AmalLanguage.en: 'Language',
      AmalLanguage.ha: 'Harshe',
      AmalLanguage.yo: 'Èdè',
      AmalLanguage.ig: 'Asụsụ',
    },
    'seller_dashboard': {
      AmalLanguage.en: 'Seller Dashboard',
      AmalLanguage.ha: 'Allon Mai Siyarwa',
      AmalLanguage.yo: 'Pátákó Olùtà',
      AmalLanguage.ig: 'Ụlọ Ọrụ Onye Na-ere Ahịa',
    },
    'admin_dashboard': {
      AmalLanguage.en: 'Admin Dashboard',
      AmalLanguage.ha: 'Allon Gudanarwa',
      AmalLanguage.yo: 'Pátákó Alákòóso',
      AmalLanguage.ig: 'Ụlọ Ọrụ Onye Nlekọta',
    },
  };

  static String lookup(AmalLanguage lang, String key) {
    final map = _values[key];
    if (map == null) return key;
    return map[lang] ?? map[AmalLanguage.en] ?? key;
  }
}
