import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/alerts_state.dart';
import '../state/cart_state.dart';
import '../state/locale_state.dart';
import '../state/wishlist_state.dart';
import '../theme/app_theme.dart';
import '../widgets/update_dialog.dart';
import 'account_screen.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'shop_screen.dart';
import 'wishlist_screen.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  late int _index = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(checkAndPromptForUpdate(context));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = context.watch<CartState>().itemCount;
    final wishCount = context.watch<WishlistState>().count;
    int unreadAlerts = 0;
    String? bannerTitle;
    String? bannerBody;
    AlertsState? alertsState;
    try {
      alertsState = context.watch<AlertsState>();
      unreadAlerts = alertsState.unreadCount;
      bannerTitle = alertsState.latestBannerTitle;
      bannerBody = alertsState.latestBannerBody;
    } catch (_) {}

    String tr(String key, String fallback) {
      try {
        return context.watch<LocaleState>().t(key);
      } catch (_) {
        return fallback;
      }
    }

    final pages = [
      HomeScreen(onBrowseAll: () => setState(() => _index = 1)),
      const ShopScreen(),
      const WishlistScreen(),
      const CartScreen(),
      const AccountScreen(),
    ];

    return Scaffold(
      body: Column(
        children: [
          if (bannerTitle != null)
            SafeArea(
              bottom: false,
              child: Material(
                color: AmalColors.navy,
                child: ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.notifications_active,
                    color: AmalColors.goldSoft,
                  ),
                  title: Text(
                    bannerTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  subtitle: (bannerBody ?? '').isEmpty
                      ? null
                      : Text(
                          bannerBody!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AmalColors.goldSoft,
                            fontSize: 11.5,
                          ),
                        ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white, size: 18),
                    onPressed: () => alertsState?.dismissBanner(),
                  ),
                  onTap: () {
                    alertsState?.dismissBanner();
                    setState(() => _index = 4);
                  },
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(index: _index, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        backgroundColor: Colors.white,
        indicatorColor: AmalColors.gold.withValues(alpha: 0.22),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: tr('home', 'Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(Icons.storefront_rounded),
            label: tr('shop', 'Shop'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: wishCount > 0,
              label: Text('$wishCount'),
              child: const Icon(Icons.favorite_border),
            ),
            selectedIcon: Badge(
              isLabelVisible: wishCount > 0,
              label: Text('$wishCount'),
              child: const Icon(Icons.favorite),
            ),
            label: tr('wishlist', 'Wishlist'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: cartCount > 0,
              label: Text('$cartCount'),
              child: const Icon(Icons.shopping_bag),
            ),
            label: tr('cart', 'Cart'),
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadAlerts > 0,
              label: Text('$unreadAlerts'),
              child: const Icon(Icons.person_outline),
            ),
            selectedIcon: Badge(
              isLabelVisible: unreadAlerts > 0,
              label: Text('$unreadAlerts'),
              child: const Icon(Icons.person),
            ),
            label: tr('account', 'Account'),
          ),
        ],
      ),
    );
  }
}
