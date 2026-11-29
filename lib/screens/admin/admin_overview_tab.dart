import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/admin_models.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import '../order_detail_screen.dart';
import 'admin_widgets.dart';

class AdminOverviewTab extends StatefulWidget {
  const AdminOverviewTab({super.key, required this.onJumpToTab});

  final ValueChanged<int> onJumpToTab;

  @override
  State<AdminOverviewTab> createState() => _AdminOverviewTabState();
}

class _AdminOverviewTabState extends State<AdminOverviewTab> {
  AdminOverviewStats? _stats;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stats = await context.read<AdminService>().fetchOverview();
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load dashboard overview.');
    }
  }

  Future<void> _quickRestock(Product product) async {
    final input = await promptAdminText(
      context,
      title: 'Restock ${product.name}',
      hintText: 'Enter new stock quantity',
      confirmLabel: 'Update stock',
      initialValue: '${product.stock <= 0 ? 10 : product.stock + 10}',
    );
    if (input == null || !mounted) return;
    final next = int.tryParse(input);
    if (next == null || next < 0) {
      showAdminSnack(context, 'Enter a valid non-negative number.', error: true);
      return;
    }
    try {
      await context.read<AdminService>().updateProductStock(product.id, next);
      if (!mounted) return;
      showAdminSnack(context, 'Stock updated to $next.');
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_stats == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _stats == null) {
      return AdminEmptyView(
        icon: Icons.analytics_outlined,
        title: 'Overview unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final s = _stats!;
    final mom = s.monthOverMonthPercent;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [AmalColors.navyDeep, AmalColors.navy],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'REVENUE THIS MONTH',
                        style: TextStyle(
                          color: AmalColors.goldSoft,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 28),
                      ),
                      onPressed: () => widget.onJumpToTab(8),
                      child: const Text('Finance report →'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  formatNaira(s.thisMonthRevenue),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Previous month ${formatNaira(s.prevMonthRevenue)}'
                  '${mom == null ? '' : ' · ${mom >= 0 ? '+' : ''}$mom%'}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Counted from verified paid orders only.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.15,
            children: [
              AdminStatTile(
                label: 'Total products',
                value: '${s.productCount}',
                icon: Icons.inventory_2_outlined,
              ),
              AdminStatTile(
                label: 'Active products',
                value: '${s.activeProducts}',
                icon: Icons.check_circle_outline,
                valueColor: AmalColors.success,
              ),
              AdminStatTile(
                label: 'Total orders',
                value: '${s.orderCount}',
                icon: Icons.receipt_long_outlined,
              ),
              AdminStatTile(
                label: 'Paid orders',
                value: '${s.paidOrders}',
                icon: Icons.payments_outlined,
                valueColor: AmalColors.navy,
              ),
              AdminStatTile(
                label: 'Pending payments',
                value: '${s.pendingPayments}',
                icon: Icons.hourglass_bottom_outlined,
                valueColor: s.pendingPayments > 0
                    ? const Color(0xFFB4690E)
                    : AmalColors.ink,
              ),
              AdminStatTile(
                label: 'Customers',
                value: '${s.customersCount}',
                icon: Icons.people_outline,
              ),
              AdminStatTile(
                label: 'Units sold',
                value: '${s.unitsSold}',
                icon: Icons.local_fire_department_outlined,
              ),
              AdminStatTile(
                label: 'Low / Out of stock',
                value: '${s.lowStock} / ${s.outOfStock}',
                icon: Icons.warning_amber_rounded,
                valueColor: s.outOfStock > 0
                    ? AmalColors.danger
                    : AmalColors.ink,
              ),
            ],
          ),
          const SizedBox(height: 16),
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Needs attention (Low stock)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => widget.onJumpToTab(2),
                      child: const Text('All products'),
                    ),
                  ],
                ),
                if (s.needsAttention.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Stock levels look healthy.',
                      style: TextStyle(color: AmalColors.muted),
                    ),
                  )
                else
                  for (final p in s.needsAttention)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${p.status} · ${formatNaira(p.effectivePrice)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AdminBadge(
                            label: p.stock <= 0 ? 'Out of stock' : '${p.stock} left',
                            color: p.stock <= 0
                                ? AmalColors.danger
                                : const Color(0xFFB4690E),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Restock',
                            icon: const Icon(
                              Icons.add_box_outlined,
                              size: 20,
                              color: AmalColors.navy,
                            ),
                            onPressed: () => _quickRestock(p),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Best sellers',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => widget.onJumpToTab(2),
                      child: const Text('Manage'),
                    ),
                  ],
                ),
                if (s.bestSellers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No products yet.',
                      style: TextStyle(color: AmalColors.muted),
                    ),
                  )
                else
                  for (final p in s.bestSellers)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(formatNaira(p.effectivePrice)),
                      trailing: Text(
                        '${p.soldCount} sold',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AmalColors.navy,
                        ),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Recent orders',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => widget.onJumpToTab(1),
                      child: const Text('Manage orders'),
                    ),
                  ],
                ),
                if (s.recentOrders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No orders yet.',
                      style: TextStyle(color: AmalColors.muted),
                    ),
                  )
                else
                  for (final o in s.recentOrders)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              OrderDetailScreen(reference: o.reference),
                        ),
                      ),
                      title: Text(
                        o.reference,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        '${o.customerName}'
                        '${o.createdAt == null ? '' : ' · ${DateFormat('d MMM').format(o.createdAt!.toLocal())}'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatNaira(o.total),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: AmalColors.navy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          AdminBadge(
                            label: statusLabel(o.paymentStatus),
                            color: statusBadgeColor(o.paymentStatus),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
