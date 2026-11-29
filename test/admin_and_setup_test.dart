import 'package:amal_marketplace/screens/account_screen.dart';
import 'package:amal_marketplace/screens/admin/admin_dashboard_screen.dart';
import 'package:amal_marketplace/screens/setup_screen.dart';
import 'package:amal_marketplace/services/admin_service.dart';
import 'package:amal_marketplace/services/catalog_service.dart';
import 'package:amal_marketplace/services/order_api.dart';
import 'package:amal_marketplace/state/auth_state.dart';
import 'package:amal_marketplace/state/cart_state.dart';
import 'package:amal_marketplace/state/setup_state.dart';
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
      child: MaterialApp(home: child),
    );
  }

  test('SetupState persists preferences and detects free delivery zones', () async {
    final setup = SetupState(prefs);
    expect(setup.completed, isFalse);
    expect(setup.preferredState, 'Adamawa');

    await setup.savePreferences(
      selectedRole: 'admin',
      preferredState: 'Adamawa',
      preferredCity: 'Jimeta',
      preferredStreet: 'Block F, Shop 250',
      promoAlertsEnabled: false,
      completed: true,
    );

    expect(setup.isFreeDeliveryZone, isTrue);
    expect(setup.estimatedStandardFee, 0);

    final reloaded = SetupState(prefs);
    expect(reloaded.completed, isTrue);
    expect(reloaded.selectedRole, 'admin');
    expect(reloaded.preferredCity, 'Jimeta');
    expect(reloaded.promoAlertsEnabled, isFalse);
  });

  testWidgets('SetupScreen walks through role, location, alerts and finish', (
    tester,
  ) async {
    final setup = SetupState(prefs);
    final auth = FakeAuthController(
      signedIn: true,
      isAdmin: true,
      name: 'Admin Imam',
      email: 'imamahmadumar9@gmail.com',
    );

    await tester.pumpWidget(
      wrap(const SetupScreen(), auth: auth, setupState: setup),
    );
    await tester.pumpAndSettle();

    expect(find.text('How will you use AMAL?'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Set your default delivery area'), findsOneWidget);
    await tester.tap(find.text('Jimeta'));
    await tester.pumpAndSettle();
    expect(
      find.text('Free delivery unlocked for this selection!'),
      findsOneWidget,
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Notification preferences'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Admin workspace ready'), findsOneWidget);
    expect(find.text('Finish & open Admin'), findsOneWidget);
  });

  testWidgets('AdminDashboardScreen blocks non-admin users', (tester) async {
    await tester.pumpWidget(
      wrap(
        const AdminDashboardScreen(),
        auth: FakeAuthController(signedIn: true, isAdmin: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin access only'), findsOneWidget);
    expect(find.text('REVENUE THIS MONTH'), findsNothing);
  });

  testWidgets('AdminDashboardScreen loads overview, orders, products, setup', (
    tester,
  ) async {
    final adminService = FakeAdminService();
    final auth = FakeAuthController(
      signedIn: true,
      isAdmin: true,
      name: 'Admin Imam',
    );

    await tester.pumpWidget(
      wrap(
        const AdminDashboardScreen(),
        auth: auth,
        adminService: adminService,
      ),
    );
    await tester.pumpAndSettle();

    // Overview tab
    expect(find.text('REVENUE THIS MONTH'), findsOneWidget);
    expect(find.text('₦150,000'), findsOneWidget);

    // Orders tab
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('AMAL-1001'), findsOneWidget);
    expect(find.text('Mark paid'), findsOneWidget);

    // Products tab
    await tester.tap(find.text('Products'));
    await tester.pumpAndSettle();
    expect(find.text('Smart Watch'), findsOneWidget);
    expect(find.text('Add product'), findsOneWidget);

    // Categories tab
    await tester.tap(find.text('Categories'));
    await tester.pumpAndSettle();
    expect(find.text('Electronics'), findsOneWidget);

    // Promotions tab
    await tester.tap(find.text('Promotions'));
    await tester.pumpAndSettle();
    expect(find.text('AMAL10'), findsOneWidget);

    // Sellers tab
    await tester.tap(find.text('Sellers'));
    await tester.pumpAndSettle();
    expect(find.text('Jimeta Gadgets'), findsOneWidget);

    // Setup tab (scroll tab bar first)
    await tester.ensureVisible(find.text('Setup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setup'));
    await tester.pumpAndSettle();
    expect(find.text('Store Setup Checklist'), findsOneWidget);

    final setupScroll = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Notification Setup'),
      300,
      scrollable: setupScroll,
    );
    expect(find.text('Notification Setup'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Marketplace Rules & Split'),
      300,
      scrollable: setupScroll,
    );
    expect(find.text('Marketplace Rules & Split'), findsOneWidget);
  });

  testWidgets('AccountScreen shows Admin Dashboard banner only for admins', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const AccountScreen(),
        auth: FakeAuthController(signedIn: true, isAdmin: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Admin Dashboard'), findsOneWidget);

    await tester.pumpWidget(
      wrap(
        const AccountScreen(),
        auth: FakeAuthController(signedIn: true, isAdmin: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Admin Dashboard'), findsNothing);
  });
}
