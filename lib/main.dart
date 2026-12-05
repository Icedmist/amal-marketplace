import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/brand.dart';
import 'config/supabase_config.dart';
import 'screens/shell_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/admin_service.dart';
import 'services/catalog_service.dart';
import 'services/order_api.dart';
import 'services/update_service.dart';
import 'state/alerts_state.dart';
import 'state/auth_state.dart';
import 'state/cart_state.dart';
import 'state/delivery_zones_state.dart';
import 'state/locale_state.dart';
import 'state/recommendation_state.dart';
import 'state/setup_state.dart';
import 'state/wishlist_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  final prefs = await SharedPreferences.getInstance();
  final seenWelcome = prefs.getBool(WelcomeScreen.seenKey) ?? false;

  runApp(AmalApp(prefs: prefs, seenWelcome: seenWelcome));
}

class AmalApp extends StatelessWidget {
  const AmalApp({super.key, required this.prefs, required this.seenWelcome});

  final SharedPreferences prefs;
  final bool seenWelcome;

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    return MultiProvider(
      providers: [
        Provider<SupabaseClient>.value(value: supabase),
        Provider<CatalogService>(create: (_) => CatalogService(supabase)),
        Provider<AdminService>(create: (_) => SupabaseAdminService(supabase)),
        Provider<UpdateService>(create: (_) => AmalUpdateService(prefs: prefs)),
        Provider<OrderApi>(
          create: (_) => MobileOrderApi(
            supabase: supabase,
            baseUrl: AmalBrand.webAppUrl,
          ),
        ),
        ChangeNotifierProvider<AuthController>(
          create: (_) => SupabaseAuthController(supabase),
        ),
        ChangeNotifierProvider(create: (_) => AlertsState(supabase)),
        ChangeNotifierProvider(create: (_) => LocaleState(prefs)),
        ChangeNotifierProvider(create: (_) => DeliveryZonesState(prefs)),
        ChangeNotifierProvider(create: (_) => RecommendationState(prefs)),
        ChangeNotifierProvider(create: (_) => SetupState(prefs)),
        ChangeNotifierProvider(create: (_) => CartState(prefs)),
        ChangeNotifierProvider(create: (_) => WishlistState(prefs)),
      ],
      child: MaterialApp(
        title: 'AMAL Market Link',
        debugShowCheckedModeBanner: false,
        theme: AmalTheme.light(),
        home: seenWelcome ? const ShellScreen() : const WelcomeScreen(),
      ),
    );
  }
}
