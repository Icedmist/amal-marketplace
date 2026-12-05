import 'package:amal_marketplace/config/brand.dart';
import 'package:amal_marketplace/models/product.dart';
import 'package:amal_marketplace/screens/auth_screen.dart';
import 'package:amal_marketplace/screens/product_detail_screen.dart';
import 'package:amal_marketplace/screens/seller/seller_dashboard_screen.dart';
import 'package:amal_marketplace/screens/seller_shop_screen.dart';
import 'package:amal_marketplace/screens/visual_search_screen.dart';
import 'package:amal_marketplace/services/catalog_service.dart';
import 'package:amal_marketplace/services/order_api.dart';
import 'package:amal_marketplace/state/auth_state.dart';
import 'package:amal_marketplace/state/cart_state.dart';
import 'package:amal_marketplace/state/delivery_zones_state.dart';
import 'package:amal_marketplace/state/locale_state.dart';
import 'package:amal_marketplace/state/recommendation_state.dart';
import 'package:amal_marketplace/state/wishlist_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget wrap(
    Widget child, {
    CatalogService? catalog,
    AuthController? auth,
  }) {
    return MultiProvider(
      providers: [
        Provider<CatalogService>.value(value: catalog ?? FakeCatalogService()),
        Provider<OrderApi>.value(value: FakeOrderApi()),
        ChangeNotifierProvider<AuthController>.value(
          value: auth ?? FakeAuthController(),
        ),
        ChangeNotifierProvider(create: (_) => LocaleState(prefs)),
        ChangeNotifierProvider(create: (_) => DeliveryZonesState(prefs)),
        ChangeNotifierProvider(create: (_) => RecommendationState(prefs)),
        ChangeNotifierProvider(create: (_) => CartState(prefs)),
        ChangeNotifierProvider(create: (_) => WishlistState(prefs)),
      ],
      child: MaterialApp(home: child),
    );
  }

  test('LocaleState switches across English, Hausa, Yoruba, and Igbo', () async {
    final locale = LocaleState(prefs);
    expect(locale.language, AmalLanguage.en);
    expect(locale.t('home'), 'Home');

    await locale.setLanguage(AmalLanguage.ha);
    expect(locale.t('home'), 'Gida');
    expect(locale.t('shop'), 'Kasuwa');

    await locale.setLanguage(AmalLanguage.yo);
    expect(locale.t('home'), 'Ilé');

    await locale.setLanguage(AmalLanguage.ig);
    expect(locale.t('home'), 'Ụlọ');

    final reloaded = LocaleState(prefs);
    expect(reloaded.language, AmalLanguage.ig);
  });

  test('DeliveryZonesState uses admin-set area fees at checkout', () async {
    final zones = DeliveryZonesState(prefs);
    expect(
      zones.feeFor(method: 'standard', state: 'Adamawa', city: 'Jimeta'),
      0,
    );

    await zones.upsertArea(
      const DeliveryArea(
        id: 'zone-custom-wuse',
        state: 'FCT - Abuja',
        areaName: 'Wuse',
        standardFee: 1800,
        expressFee: 3200,
      ),
    );

    expect(
      zones.feeFor(method: 'standard', state: 'FCT - Abuja', city: 'Wuse 2'),
      1800,
    );
    expect(
      zones.feeFor(method: 'express', state: 'FCT - Abuja', city: 'Wuse'),
      3200,
    );
    expect(
      zones.feeFor(method: 'pickup', state: 'FCT - Abuja', city: 'Wuse'),
      0,
    );
  });

  test('RecommendationState prioritizes searched and viewed categories', () async {
    final recs = RecommendationState(prefs);
    final shoes = buildProduct(
      id: 'p-shoe',
      name: 'Running Sneakers',
      categoryId: 'cat-shoes',
    );
    final phone = buildProduct(
      id: 'p-phone',
      name: 'Android Smartphone',
      categoryId: 'cat-phones',
    );
    final otherShoe = buildProduct(
      id: 'p-shoe-2',
      name: 'Canvas Sneakers',
      categoryId: 'cat-shoes',
    );

    await recs.recordSearch('sneakers');
    await recs.recordView(shoes);

    final ranked = recs.rankRecommendations([phone, shoes, otherShoe]);
    expect(ranked.first.id, 'p-shoe-2');
  });

  test('Visual search classifies dominant RGB colors cleanly', () {
    expect(classifyRgbColor(20, 20, 20), 'Black');
    expect(classifyRgbColor(245, 245, 245), 'White');
    expect(classifyRgbColor(220, 30, 30), 'Red');
    expect(classifyRgbColor(25, 90, 220), 'Blue');
    expect(classifyRgbColor(30, 160, 60), 'Green');
  });

  test('Public shareable URLs are formatted cleanly for products and shops', () {
    expect(
      AmalBrand.productShareUrl('samsung-a55'),
      'https://amal-market-place.lovable.app/product/samsung-a55',
    );
    expect(
      AmalBrand.sellerShopShareUrl('seller-123'),
      'https://amal-market-place.lovable.app/shop?seller=seller-123',
    );
  });

  testWidgets(
    'ProductDetailScreen hides raw SEO/keywords while showing real specs & share',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2700);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final product = buildProduct(
        id: 'p-seo',
        name: 'Classic Cotton Tee',
        slug: 'classic-cotton-tee',
        specifications: const {
          'seo_title': 'RAW SEO TITLE DO NOT SHOW',
          'seo_description': 'RAW SEO DESC DO NOT SHOW',
          'keywords': ['cheap', 'tshirt', 'nigeria'],
          'product_type': 'apparel_internal',
          'Material': '100% Cotton',
        },
      );
      final service = FakeCatalogService(products: [product]);

      await tester.pumpWidget(
        wrap(
          ProductDetailScreen(slug: product.slug, preview: product),
          catalog: service,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.share_outlined), findsOneWidget);
      expect(find.text('RAW SEO TITLE DO NOT SHOW'), findsNothing);
      expect(find.text('RAW SEO DESC DO NOT SHOW'), findsNothing);
      expect(find.text('cheap, tshirt, nigeria'), findsNothing);
      expect(find.text('apparel_internal'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('100% Cotton'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('100% Cotton'), findsOneWidget);
    },
  );

  testWidgets('SellerShopScreen renders seller info, share button and items', (
    tester,
  ) async {
    const seller = PublicSeller(
      id: 'seller-1',
      businessName: 'Jimeta Tech Hub',
      city: 'Jimeta',
      state: 'Adamawa',
    );
    const product = Product(
      id: 'sp-1',
      name: 'Fast Charger 65W',
      slug: 'fast-charger-65w',
      price: 12000,
      stock: 8,
      sellerId: 'seller-1',
    );
    final service = FakeCatalogService(
      products: const [product],
      sellers: const {'seller-1': seller},
    );

    await tester.pumpWidget(
      wrap(const SellerShopScreen(sellerId: 'seller-1'), catalog: service),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jimeta Tech Hub'), findsWidgets);
    expect(find.text('Share shop'), findsOneWidget);
    expect(find.text('Fast Charger 65W'), findsOneWidget);
  });

  testWidgets('VisualSearchScreen offers camera and gallery search options', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const VisualSearchScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Camera & Photo Search'), findsOneWidget);
    expect(find.text('Take photo'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
  });

  testWidgets('Approved seller redirects to SellerDashboardScreen on sign in', (
    tester,
  ) async {
    final auth = FakeAuthController(
      signedIn: false,
      sellerIdOverride: 'seller-1',
      sellerBusinessNameOverride: 'Jimeta Gadgets',
      sellerStatusOverride: 'approved',
    );

    await tester.pumpWidget(wrap(const AuthScreen(), auth: auth));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email address'),
      'seller@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await tester.pumpAndSettle();

    expect(find.byType(SellerDashboardScreen), findsOneWidget);
  });
}
