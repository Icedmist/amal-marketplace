import 'package:amal_marketplace/models/admin_models.dart';
import 'package:amal_marketplace/screens/account_screen.dart';
import 'package:amal_marketplace/screens/admin/admin_dashboard_screen.dart';
import 'package:amal_marketplace/screens/auth_screen.dart';
import 'package:amal_marketplace/screens/privacy_policy_screen.dart';
import 'package:amal_marketplace/screens/setup_screen.dart';
import 'package:amal_marketplace/services/admin_service.dart';
import 'package:amal_marketplace/services/catalog_service.dart';
import 'package:amal_marketplace/services/order_api.dart';
import 'package:amal_marketplace/services/update_service.dart';
import 'package:amal_marketplace/state/auth_state.dart';
import 'package:amal_marketplace/state/cart_state.dart';
import 'package:amal_marketplace/state/setup_state.dart';
import 'package:amal_marketplace/state/wishlist_state.dart';
import 'package:amal_marketplace/theme/app_theme.dart';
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
    AuthController? auth,
    AdminService? adminService,
    SetupState? setupState,
  }) {
    return MultiProvider(
      providers: [
        Provider<CatalogService>.value(value: FakeCatalogService()),
        Provider<OrderApi>.value(value: FakeOrderApi()),
        Provider<AdminService>.value(value: adminService ?? FakeAdminService()),
        ChangeNotifierProvider<AuthController>.value(
          value: auth ?? FakeAuthController(),
        ),
        ChangeNotifierProvider<SetupState>.value(
          value: setupState ?? SetupState(prefs),
        ),
        ChangeNotifierProvider<CartState>.value(value: CartState(prefs)),
        ChangeNotifierProvider<WishlistState>.value(
          value: WishlistState(prefs),
        ),
      ],
      child: MaterialApp(
        theme: AmalTheme.light(useGoogleFonts: false),
        home: child,
      ),
    );
  }

  test('sanitizeReleaseNotes strips GitHub links, headers, and tech jargon', () {
    const raw = '''
## What's Changed
* feat(shop): Faster product search and smoother checkout by @Icedmist in https://github.com/Icedmist/amal-marketplace/pull/12
* fix: Improved variant color swatches by @Icedmist in https://github.com/Icedmist/amal-marketplace/pull/13
* chore: Update Supabase RLS policies and ProGuard rules
**Full Changelog**: https://github.com/Icedmist/amal-marketplace/compare/v1.5.0...v1.6.0
''';

    final cleaned = sanitizeReleaseNotes(raw);
    expect(cleaned, isNotNull);
    expect(cleaned, contains('Faster product search and smoother checkout'));
    expect(cleaned, contains('Improved variant color swatches'));
    expect(cleaned!.toLowerCase(), isNot(contains('github')));
    expect(cleaned.toLowerCase(), isNot(contains('supabase')));
    expect(cleaned.toLowerCase(), isNot(contains('proguard')));
    expect(cleaned, isNot(contains('@Icedmist')));
    expect(cleaned, isNot(contains('Full Changelog')));
  });

  test('AdminProductDraft preserves slug on update and generates unique slug on create', () {
    const createDraft = AdminProductDraft(
      name: 'Royal Gold Watch',
      price: 45000,
      stock: 5,
    );
    final createPayload = createDraft.toPayload(isUpdate: false);
    expect(createPayload['slug'], startsWith('royal-gold-watch-'));

    const editWithoutSlug = AdminProductDraft(
      id: 'p-123',
      name: 'Royal Gold Watch Renamed',
      price: 42000,
      stock: 4,
    );
    final editPayload = editWithoutSlug.toPayload(isUpdate: true);
    expect(editPayload.containsKey('slug'), isFalse);

    const editWithExistingSlug = AdminProductDraft(
      id: 'p-123',
      slug: 'royal-gold-watch',
      name: 'Royal Gold Watch Renamed',
      price: 42000,
      stock: 4,
    );
    expect(
      editWithExistingSlug.toPayload(isUpdate: true)['slug'],
      'royal-gold-watch',
    );
  });

  test('AmalTheme.light removes M3 surface tinting and configures clean contrast', () {
    final theme = AmalTheme.light(useGoogleFonts: false);
    expect(theme.appBarTheme.surfaceTintColor, Colors.transparent);
    expect(theme.cardTheme.surfaceTintColor, Colors.transparent);
    expect(theme.dialogTheme.surfaceTintColor, Colors.transparent);
    expect(theme.bottomSheetTheme.surfaceTintColor, Colors.transparent);
    expect(theme.navigationBarTheme.surfaceTintColor, Colors.transparent);
    expect(theme.navigationBarTheme.backgroundColor, Colors.white);
    expect(theme.segmentedButtonTheme.style, isNotNull);
  });

  testWidgets('AdminDashboardScreen shows verifying spinner before role loads', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const AdminDashboardScreen(),
        auth: FakeAuthController(
          signedIn: true,
          isAdmin: false,
          isRoleLoaded: false,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Verifying administrator access…'), findsOneWidget);
    expect(find.text('Admin access only'), findsNothing);
  });

  testWidgets('AuthScreen exposes zero tech-stack references and links Privacy Policy', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const AuthScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Supabase'), findsNothing);
    expect(find.textContaining('GitHub'), findsNothing);
    expect(find.text('Read Privacy Policy'), findsOneWidget);

    await tester.ensureVisible(find.text('Read Privacy Policy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.text('AMAL Market Link Privacy Policy'), findsOneWidget);
  });

  testWidgets('SetupScreen exposes zero tech-stack references', (tester) async {
    await tester.pumpWidget(
      wrap(const SetupScreen(), auth: FakeAuthController(signedIn: false)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage Store (Admin)'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Supabase'), findsNothing);
    expect(
      find.textContaining('verify your administrator access'),
      findsOneWidget,
    );
  });

  testWidgets('PrivacyPolicyScreen renders required Google Play policy details', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const PrivacyPolicyScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('AMAL Market Link Privacy Policy'), findsOneWidget);
    expect(find.text('1. Information we collect'), findsOneWidget);
    expect(find.text('2. Payment security'), findsOneWidget);
  });

  testWidgets('AccountScreen Profile tab exposes Privacy Policy and Delete account dialog', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const AccountScreen(),
        auth: FakeAuthController(
          signedIn: true,
          name: 'Amina Buyer',
          email: 'amina@example.com',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    final listScroll = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .last;
    await tester.scrollUntilVisible(
      find.text('Privacy Policy'),
      300,
      scrollable: listScroll,
    );
    expect(find.text('Privacy Policy'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Delete account'),
      300,
      scrollable: listScroll,
    );
    expect(find.text('Delete account'), findsOneWidget);

    await tester.ensureVisible(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsOneWidget);
    expect(find.text('Request deletion'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Delete your account?'), findsNothing);
  });
}
