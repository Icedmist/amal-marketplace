import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/admin_models.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import 'admin_widgets.dart';

/* --------------------------------------------------------------- customers */

class AdminCustomersTab extends StatefulWidget {
  const AdminCustomersTab({super.key});

  @override
  State<AdminCustomersTab> createState() => _AdminCustomersTabState();
}

class _AdminCustomersTabState extends State<AdminCustomersTab> {
  List<AdminCustomer>? _customers;
  String? _error;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await context.read<AdminService>().fetchCustomers();
      if (!mounted) return;
      setState(() {
        _customers = rows;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load customers.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_customers == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _customers == null) {
      return AdminEmptyView(
        icon: Icons.people_outline,
        title: 'Customers unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final all = _customers ?? const <AdminCustomer>[];
    final q = _search.trim().toLowerCase();
    final rows = all.where((c) {
      if (q.isEmpty) return true;
      return (c.fullName ?? '').toLowerCase().contains(q) ||
          (c.email ?? '').toLowerCase().contains(q) ||
          (c.phone ?? '').contains(q);
    }).toList();

    final buyers = all.where((c) => c.ordersCount > 0).length;
    final totalSpend = all.fold<double>(0, (s, c) => s + c.totalSpend);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.5,
            children: [
              AdminStatTile(label: 'Registered', value: '${all.length}'),
              AdminStatTile(label: 'Buyers', value: '$buyers'),
              AdminStatTile(
                label: 'Spend',
                value: formatNaira(totalSpend),
                valueColor: AmalColors.navy,
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search name, email or phone',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            const AdminEmptyView(
              icon: Icons.people_outline,
              title: 'No customers found',
              message: 'Registered accounts will appear here.',
            )
          else
            for (final c in rows)
              AdminCard(
                margin: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFFEAF1FB),
                      child: Text(
                        ((c.fullName ?? '').trim().isEmpty
                                ? 'C'
                                : c.fullName!.trim().substring(0, 1))
                            .toUpperCase(),
                        style: const TextStyle(
                          color: AmalColors.navy,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                (c.fullName ?? '').trim().isEmpty
                                    ? 'Unnamed customer'
                                    : c.fullName!.trim(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              if (c.roles.contains('admin'))
                                const AdminBadge(
                                  label: 'Admin',
                                  color: AmalColors.navy,
                                ),
                              if (c.roles.contains('seller'))
                                const AdminBadge(
                                  label: 'Seller',
                                  color: AmalColors.success,
                                ),
                            ],
                          ),
                          if ((c.email ?? '').isNotEmpty)
                            Text(
                              c.email!,
                              style: const TextStyle(
                                color: AmalColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          if ((c.phone ?? '').isNotEmpty)
                            InkWell(
                              onTap: () => launchUrl(
                                Uri(scheme: 'tel', path: c.phone!),
                              ),
                              child: Text(
                                c.phone!,
                                style: const TextStyle(
                                  color: AmalColors.navy,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          if (c.createdAt != null)
                            Text(
                              'Joined ${DateFormat('d MMM yyyy').format(c.createdAt!.toLocal())}',
                              style: const TextStyle(
                                color: AmalColors.muted,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatNaira(c.totalSpend),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: AmalColors.navy,
                          ),
                        ),
                        Text(
                          '${c.paidOrdersCount}/${c.ordersCount} paid',
                          style: const TextStyle(
                            color: AmalColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/* ----------------------------------------------------------------- reviews */

class AdminReviewsTab extends StatefulWidget {
  const AdminReviewsTab({super.key});

  @override
  State<AdminReviewsTab> createState() => _AdminReviewsTabState();
}

class _AdminReviewsTabState extends State<AdminReviewsTab> {
  List<AdminReview>? _reviews;
  String? _error;
  String _search = '';
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await context.read<AdminService>().fetchReviews();
      if (!mounted) return;
      setState(() {
        _reviews = rows;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load reviews.');
    }
  }

  Future<void> _delete(AdminReview r) async {
    final ok = await confirmAdminAction(
      context,
      title: 'Delete review?',
      message: 'Remove this review permanently? This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.read<AdminService>().deleteReview(r.id);
      if (!mounted) return;
      showAdminSnack(context, 'Review deleted.');
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_reviews == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _reviews == null) {
      return AdminEmptyView(
        icon: Icons.rate_review_outlined,
        title: 'Reviews unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final all = _reviews ?? const <AdminReview>[];
    final q = _search.trim().toLowerCase();
    final rows = all.where((r) {
      if (_filter == 'verified' && !r.isVerified) return false;
      if (_filter != 'all' && _filter != 'verified') {
        if (r.rating != int.tryParse(_filter)) return false;
      }
      if (q.isEmpty) return true;
      return (r.authorName ?? '').toLowerCase().contains(q) ||
          (r.comment ?? '').toLowerCase().contains(q) ||
          (r.productName ?? '').toLowerCase().contains(q);
    }).toList();

    final avg = all.isEmpty
        ? 0.0
        : all.fold<int>(0, (s, r) => s + r.rating) / all.length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.6,
            children: [
              AdminStatTile(label: 'Reviews', value: '${all.length}'),
              AdminStatTile(
                label: 'Average',
                value: '${avg.toStringAsFixed(1)} ★',
                valueColor: AmalColors.navy,
              ),
              AdminStatTile(
                label: 'Verified',
                value: '${all.where((r) => r.isVerified).length}',
                valueColor: AmalColors.success,
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search product, customer or comment',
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
                  ('verified', 'Verified'),
                  ('5', '5 ★'),
                  ('4', '4 ★'),
                  ('3', '3 ★'),
                  ('2', '2 ★'),
                  ('1', '1 ★'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _filter == f.$1,
                      onSelected: (_) => setState(() => _filter = f.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (rows.isEmpty)
            const AdminEmptyView(
              icon: Icons.rate_review_outlined,
              title: 'No matching reviews',
              message: 'Customer product reviews appear here.',
            )
          else
            for (final r in rows)
              AdminCard(
                margin: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                (r.authorName ?? '').isEmpty
                                    ? 'Customer'
                                    : r.authorName!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '★' * r.rating,
                                style: const TextStyle(
                                  color: AmalColors.gold,
                                  fontSize: 13,
                                ),
                              ),
                              if (r.isVerified)
                                const AdminBadge(
                                  label: 'Verified',
                                  color: AmalColors.success,
                                ),
                            ],
                          ),
                          if ((r.productName ?? '').isNotEmpty)
                            Text(
                              r.productName!,
                              style: const TextStyle(
                                color: AmalColors.navy,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          const SizedBox(height: 4),
                          Text(
                            (r.comment ?? '').isEmpty
                                ? 'No written comment.'
                                : r.comment!,
                            style: const TextStyle(
                              color: AmalColors.muted,
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete review',
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AmalColors.danger,
                        size: 20,
                      ),
                      onPressed: () => _delete(r),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
