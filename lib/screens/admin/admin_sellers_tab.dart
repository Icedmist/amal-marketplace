import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/admin_models.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import 'admin_widgets.dart';

class AdminSellersTab extends StatefulWidget {
  const AdminSellersTab({super.key});

  @override
  State<AdminSellersTab> createState() => _AdminSellersTabState();
}

class _AdminSellersTabState extends State<AdminSellersTab> {
  List<AdminSeller>? _sellers;
  List<AdminSellerProduct> _products = const [];
  String? _error;
  String _filter = 'all';
  String _search = '';
  String? _expandedSellerId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await context.read<AdminService>().fetchSellersAndProducts();
      if (!mounted) return;
      setState(() {
        _sellers = result.sellers;
        _products = result.products;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load sellers.');
    }
  }

  Future<void> _changeSeller(
    AdminSeller seller,
    String status, {
    bool askReason = false,
  }) async {
    String? reason;
    if (askReason) {
      reason = await promptAdminText(
        context,
        title: status == 'rejected' ? 'Reject seller' : 'Suspend seller',
        hintText: 'Reason shown to seller (optional)',
        confirmLabel: status == 'rejected' ? 'Reject' : 'Suspend',
      );
      if (reason == null || !mounted) return;
    }
    try {
      await context.read<AdminService>().updateSellerStatus(
        seller.id,
        status,
        reason: reason,
      );
      if (!mounted) return;
      showAdminSnack(context, '${seller.businessName} set to $status.');
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  Future<void> _reviewProduct(AdminSellerProduct p, String status) async {
    String? note;
    if (status != 'approved') {
      note = await promptAdminText(
        context,
        title: 'Product note',
        hintText: 'Optional note for the seller',
        confirmLabel: status == 'rejected' ? 'Reject' : 'Suspend',
      );
      if (note == null || !mounted) return;
    }
    try {
      await context.read<AdminService>().updateSellerProductReview(
        p.id,
        status,
        note: note,
      );
      if (!mounted) return;
      showAdminSnack(
        context,
        status == 'approved'
            ? '${p.name} approved and published.'
            : '${p.name} marked $status.',
      );
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_sellers == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _sellers == null) {
      return AdminEmptyView(
        icon: Icons.storefront_outlined,
        title: 'Sellers unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final all = _sellers ?? const <AdminSeller>[];
    final q = _search.trim().toLowerCase();
    final filtered = all.where((s) {
      if (_filter != 'all' && s.status != _filter) return false;
      if (q.isEmpty) return true;
      return s.businessName.toLowerCase().contains(q) ||
          s.fullName.toLowerCase().contains(q) ||
          s.email.toLowerCase().contains(q) ||
          s.phone.contains(q);
    }).toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search business, owner, email or phone',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in const [
                  ('all', 'All'),
                  ('pending', 'Pending'),
                  ('approved', 'Approved'),
                  ('suspended', 'Suspended'),
                  ('rejected', 'Rejected'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        '${f.$2} (${f.$1 == 'all' ? all.length : all.where((s) => s.status == f.$1).length})',
                      ),
                      selected: _filter == f.$1,
                      onSelected: (_) => setState(() => _filter = f.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            const AdminEmptyView(
              icon: Icons.storefront_outlined,
              title: 'No sellers here',
              message: 'No seller registrations match this filter.',
            )
          else
            for (final s in filtered) _buildSellerCard(s),
        ],
      ),
    );
  }

  Widget _buildSellerCard(AdminSeller s) {
    final open = _expandedSellerId == s.id;
    final items = _products.where((p) => p.sellerId == s.id).toList();
    return AdminCard(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.businessName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              AdminBadge(label: s.status, color: statusBadgeColor(s.status)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${s.fullName} · ${s.phone} · ${s.email}',
            style: const TextStyle(color: AmalColors.muted, fontSize: 12),
          ),
          Text(
            '${s.city}, ${s.state}, ${s.country}',
            style: const TextStyle(color: AmalColors.muted, fontSize: 12),
          ),
          if ((s.rejectionReason ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Note: ${s.rejectionReason}',
                style: const TextStyle(
                  color: AmalColors.danger,
                  fontSize: 12,
                ),
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Sales: ${formatNaira(s.sales)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Commission: ${formatNaira(s.commission)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AmalColors.muted,
                ),
              ),
              Text(
                'Settled: ${formatNaira(s.settled)}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AmalColors.muted,
                ),
              ),
            ],
          ),
          if (s.bankName != null) ...[
            const SizedBox(height: 4),
            Text(
              'Payout: ${s.bankName} ${s.accountMasked ?? ''} · ${s.accountName ?? ''}'
              '${s.splitReady ? ' (Split ready)' : ' (Manual)'}',
              style: const TextStyle(color: AmalColors.muted, fontSize: 11.5),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (s.status != 'approved')
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () => _changeSeller(s, 'approved'),
                  child: Text(
                    s.status == 'suspended' ? 'Reactivate' : 'Approve',
                  ),
                ),
              if (s.status == 'approved')
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () =>
                      _changeSeller(s, 'suspended', askReason: true),
                  child: const Text('Suspend'),
                ),
              if (s.status != 'rejected')
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: AmalColors.danger,
                  ),
                  onPressed: () =>
                      _changeSeller(s, 'rejected', askReason: true),
                  child: const Text('Reject'),
                ),
              TextButton(
                onPressed: () => setState(
                  () => _expandedSellerId = open ? null : s.id,
                ),
                child: Text(open ? 'Hide products' : 'Products (${s.productCount})'),
              ),
            ],
          ),
          if (open) ...[
            const Divider(height: 20),
            if (items.isEmpty)
              const Text(
                'No products submitted by this seller yet.',
                style: TextStyle(color: AmalColors.muted, fontSize: 12.5),
              )
            else
              for (final p in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${formatNaira(p.price)} · ${p.reviewStatus}',
                              style: const TextStyle(
                                color: AmalColors.muted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (p.reviewStatus != 'approved')
                        TextButton(
                          onPressed: () => _reviewProduct(p, 'approved'),
                          child: const Text('Approve'),
                        ),
                      if (p.reviewStatus == 'approved')
                        TextButton(
                          onPressed: () => _reviewProduct(p, 'suspended'),
                          child: const Text('Suspend'),
                        ),
                    ],
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
