import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/auth_state.dart';
import '../../theme/app_theme.dart';
import 'admin_categories_tab.dart';
import 'admin_community_tabs.dart';
import 'admin_finance_tab.dart';
import 'admin_orders_tab.dart';
import 'admin_overview_tab.dart';
import 'admin_products_tab.dart';
import 'admin_promotions_tab.dart';
import 'admin_sellers_tab.dart';
import 'admin_setup_tab.dart';
import 'admin_widgets.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _tabs = [
    Tab(icon: Icon(Icons.dashboard_outlined, size: 18), text: 'Overview'),
    Tab(icon: Icon(Icons.receipt_long_outlined, size: 18), text: 'Orders'),
    Tab(icon: Icon(Icons.inventory_2_outlined, size: 18), text: 'Products'),
    Tab(icon: Icon(Icons.category_outlined, size: 18), text: 'Categories'),
    Tab(icon: Icon(Icons.campaign_outlined, size: 18), text: 'Promotions'),
    Tab(icon: Icon(Icons.storefront_outlined, size: 18), text: 'Sellers'),
    Tab(icon: Icon(Icons.people_outline, size: 18), text: 'Customers'),
    Tab(icon: Icon(Icons.rate_review_outlined, size: 18), text: 'Reviews'),
    Tab(
      icon: Icon(Icons.account_balance_wallet_outlined, size: 18),
      text: 'Finance',
    ),
    Tab(icon: Icon(Icons.settings_outlined, size: 18), text: 'Setup'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, _tabs.length - 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _jumpTo(int index) {
    if (index >= 0 && index < _tabs.length) {
      _tabController.animateTo(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();

    if (auth.isSignedIn && !auth.isRoleLoaded && !auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text(
                'Verifying administrator access…',
                style: TextStyle(
                  color: AmalColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!auth.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Dashboard')),
        body: AdminEmptyView(
          icon: Icons.gpp_maybe_outlined,
          title: 'Admin access only',
          message:
              'This area is restricted to AMAL administrators. Sign in with an administrator account to continue.',
          actionLabel: 'Go back',
          onAction: () => Navigator.of(context).pop(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(
              Icons.admin_panel_settings_rounded,
              color: AmalColors.navy,
              size: 22,
            ),
            SizedBox(width: 8),
            Text('AMAL Admin'),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AmalColors.navy,
          indicatorColor: AmalColors.gold,
          tabs: _tabs,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          AdminOverviewTab(onJumpToTab: _jumpTo),
          const AdminOrdersTab(),
          const AdminProductsTab(),
          const AdminCategoriesTab(),
          const AdminPromotionsTab(),
          const AdminSellersTab(),
          const AdminCustomersTab(),
          const AdminReviewsTab(),
          const AdminFinanceTab(),
          AdminSetupTab(onJumpToTab: _jumpTo),
        ],
      ),
    );
  }
}
