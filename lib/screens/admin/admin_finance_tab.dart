import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/brand.dart';
import '../../models/admin_models.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import 'admin_widgets.dart';

class AdminFinanceTab extends StatefulWidget {
  const AdminFinanceTab({super.key});

  @override
  State<AdminFinanceTab> createState() => _AdminFinanceTabState();
}

class _AdminFinanceTabState extends State<AdminFinanceTab> {
  AdminFinanceReport? _report;
  String? _error;
  int _section = 0; // 0 = Revenue, 1 = Payments, 2 = Settlements
  String _paymentFilter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final report = await context.read<AdminService>().fetchFinanceReport();
      if (!mounted) return;
      setState(() {
        _report = report;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load finance report.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_report == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _report == null) {
      return AdminEmptyView(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Finance unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final r = _report!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.1,
            children: [
              AdminStatTile(
                label: 'Verified revenue',
                value: formatNaira(r.totalPaidRevenue),
                valueColor: AmalColors.navy,
              ),
              AdminStatTile(
                label: 'Average order',
                value: formatNaira(r.averageOrderValue),
              ),
              AdminStatTile(
                label: 'AMAL commission',
                value: formatNaira(r.totalCommission),
                valueColor: AmalColors.success,
              ),
              AdminStatTile(
                label: 'Seller earnings',
                value: formatNaira(r.totalSellerEarnings),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('Revenue')),
              ButtonSegment(value: 1, label: Text('Payments')),
              ButtonSegment(value: 2, label: Text('Settlements')),
            ],
            selected: {_section},
            onSelectionChanged: (v) => setState(() => _section = v.first),
          ),
          const SizedBox(height: 12),
          if (_section == 0) _buildRevenue(r),
          if (_section == 1) _buildPayments(r),
          if (_section == 2) _buildSettlements(r),
        ],
      ),
    );
  }

  Widget _buildRevenue(AdminFinanceReport r) {
    if (r.monthlyRevenue.isEmpty) {
      return const AdminEmptyView(
        icon: Icons.bar_chart_outlined,
        title: 'No verified revenue yet',
        message: 'Paid, non-cancelled orders are grouped by month here.',
      );
    }
    return Column(
      children: [
        for (final m in r.monthlyRevenue)
          AdminCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                      Text(
                        '${m.paidOrders} paid order${m.paidOrders == 1 ? '' : 's'} · avg ${formatNaira(m.averageOrderValue)}',
                        style: const TextStyle(
                          color: AmalColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatNaira(m.revenue),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: AmalColors.navy,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPayments(AdminFinanceReport r) {
    final rows = _paymentFilter == 'all'
        ? r.payments
        : r.payments.where((p) => p.status == _paymentFilter).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final st in const [
                'all',
                'paid',
                'pending',
                'failed',
                'refunded',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(st),
                    selected: _paymentFilter == st,
                    onSelected: (_) => setState(() => _paymentFilter = st),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          const AdminEmptyView(
            icon: Icons.credit_card_outlined,
            title: 'No payments found',
            message: 'Paystack and manual payment records appear here.',
          )
        else
          for (final p in rows)
            AdminCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${p.orderReference ?? 'Order'} · ${formatNaira(p.amount)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      AdminBadge(
                        label: p.status,
                        color: statusBadgeColor(p.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Customer: ${p.customerName ?? '—'}${p.customerEmail != null ? ' (${p.customerEmail})' : ''}',
                    style: const TextStyle(
                      color: AmalColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    'Receipt: ${p.txRef ?? '—'} · ${p.provider}',
                    style: const TextStyle(
                      color: AmalColors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        p.isVerified
                            ? Icons.verified_user_outlined
                            : Icons.info_outline,
                        size: 14,
                        color: p.isVerified
                            ? AmalColors.success
                            : AmalColors.muted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        p.isVerified
                            ? 'Verified ${DateFormat('d MMM HH:mm').format(p.verifiedAt!.toLocal())}'
                            : 'Not verified by Paystack',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.isVerified
                              ? AmalColors.success
                              : AmalColors.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _buildSettlements(AdminFinanceReport r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminCard(
          margin: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: AmalColors.navy),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Payout disbursements are processed through the secured online admin portal.',
                  style: TextStyle(fontSize: 12, color: AmalColors.muted),
                ),
              ),
              TextButton(
                onPressed: () => launchUrl(
                  Uri.parse('${AmalBrand.webAppUrl}/admin/settlements'),
                  mode: LaunchMode.externalApplication,
                ),
                child: const Text('Open portal'),
              ),
            ],
          ),
        ),
        if (r.settlements.isEmpty)
          const AdminEmptyView(
            icon: Icons.account_balance_outlined,
            title: 'No settlement requests',
            message: 'Seller withdrawal requests appear here.',
          )
        else
          for (final s in r.settlements)
            AdminCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.sellerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                      AdminBadge(
                        label: s.status,
                        color: statusBadgeColor(s.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatNaira(s.amount),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: AmalColors.navy,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    '${s.bankName ?? 'Bank'} ${s.accountMasked ?? ''} · ${s.accountName ?? '—'}',
                    style: const TextStyle(
                      color: AmalColors.muted,
                      fontSize: 12,
                    ),
                  ),
                  if ((s.adminNote ?? '').isNotEmpty)
                    Text(
                      'Note: ${s.adminNote}',
                      style: const TextStyle(
                        color: AmalColors.danger,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}
