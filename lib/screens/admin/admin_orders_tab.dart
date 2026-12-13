import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/admin_models.dart';
import '../../models/order.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import '../order_detail_screen.dart';
import 'admin_widgets.dart';

class AdminOrdersTab extends StatefulWidget {
  const AdminOrdersTab({super.key});

  @override
  State<AdminOrdersTab> createState() => _AdminOrdersTabState();
}

class _AdminOrdersTabState extends State<AdminOrdersTab> {
  static const _orderStatuses = [
    'pending',
    'confirmed',
    'processing',
    'shipped',
    'out_for_delivery',
    'delivered',
    'cancelled',
  ];

  static const _paymentStatuses = [
    'pending',
    'paid',
    'failed',
    'cancelled',
    'refunded',
  ];

  List<AdminOrder>? _orders;
  String? _error;
  String _search = '';
  String _statusFilter = '';
  String _payFilter = '';
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final orders = await context.read<AdminService>().fetchOrders();
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load orders.');
    }
  }

  Future<void> _updateStatus(AdminOrder order, String nextStatus) async {
    setState(() => _busyId = order.id);
    try {
      await context.read<AdminService>().updateOrderStatus(
        order.id,
        nextStatus,
      );
      if (!mounted) return;
      showAdminSnack(
        context,
        'Order ${order.reference} updated to ${statusLabel(nextStatus)}.',
      );
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _markPaid(AdminOrder order) async {
    final ok = await confirmAdminAction(
      context,
      title: 'Mark order as paid?',
      message:
          'Confirm payment of ${formatNaira(order.total)} for ${order.reference} (${order.customerName}) has been received.',
      confirmLabel: 'Mark paid',
    );
    if (!ok || !mounted) return;
    setState(() => _busyId = order.id);
    try {
      await context.read<AdminService>().markOrderPaid(order.id);
      if (!mounted) return;
      showAdminSnack(context, '${order.reference} marked as paid.');
      await _load();
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  String _whatsAppPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('0')) return '234${digits.substring(1)}';
    return digits;
  }

  @override
  Widget build(BuildContext context) {
    if (_orders == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _orders == null) {
      return AdminEmptyView(
        icon: Icons.receipt_long_outlined,
        title: 'Orders unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final query = _search.trim().toLowerCase();
    final filtered = (_orders ?? const <AdminOrder>[]).where((o) {
      if (_statusFilter.isNotEmpty && o.status != _statusFilter) return false;
      if (_payFilter.isNotEmpty && o.paymentStatus != _payFilter) return false;
      if (query.isEmpty) return true;
      return o.reference.toLowerCase().contains(query) ||
          o.customerName.toLowerCase().contains(query) ||
          o.customerPhone.toLowerCase().contains(query) ||
          (o.txRef ?? '').toLowerCase().contains(query);
    }).toList();

    final paidSum = filtered
        .where((o) => o.paymentStatus == 'paid')
        .fold<double>(0, (sum, o) => sum + o.total);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search order number, customer or phone',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _statusFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Order status',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('All')),
                    for (final st in _orderStatuses)
                      DropdownMenuItem(value: st, child: Text(statusLabel(st))),
                  ],
                  onChanged: (v) => setState(() => _statusFilter = v ?? ''),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _payFilter,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Payment',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('All')),
                    for (final st in _paymentStatuses)
                      DropdownMenuItem(value: st, child: Text(statusLabel(st))),
                  ],
                  onChanged: (v) => setState(() => _payFilter = v ?? ''),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${filtered.length} order${filtered.length == 1 ? '' : 's'} · ${formatNaira(paidSum)} paid',
            style: const TextStyle(
              color: AmalColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            const AdminEmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'No matching orders',
              message: 'Try clearing your search or status filter.',
            )
          else
            for (final o in filtered)
              AdminCard(
                margin: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.reference,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14.5,
                                ),
                              ),
                              if (o.createdAt != null)
                                Text(
                                  DateFormat(
                                    'd MMM yyyy · HH:mm',
                                  ).format(o.createdAt!.toLocal()),
                                  style: const TextStyle(
                                    color: AmalColors.muted,
                                    fontSize: 11.5,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatNaira(o.total),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: AmalColors.navy,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              children: [
                                AdminBadge(
                                  label: statusLabel(o.paymentStatus),
                                  color: statusBadgeColor(o.paymentStatus),
                                ),
                                AdminBadge(
                                  label: statusLabel(o.status),
                                  color: statusBadgeColor(o.status),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${o.customerName} · ${o.customerPhone}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      '${o.deliveryAddress}, ${o.deliveryCity}, ${o.deliveryState} · ${deliveryMethodLabel(o.deliveryMethod)}',
                      style: const TextStyle(
                        color: AmalColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '${paymentMethodLabel(o.paymentMethod)}${o.txRef != null ? ' · Receipt ${o.txRef}' : ''}',
                      style: const TextStyle(
                        color: AmalColors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                    if (o.items.isNotEmpty) ...[
                      const Divider(height: 16),
                      for (final item in o.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            '${item.productName} ×${item.quantity} — ${formatNaira(item.lineTotal)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AmalColors.ink,
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('order-status-${o.id}-${o.status}'),
                            initialValue: _orderStatuses.contains(o.status)
                                ? o.status
                                : 'pending',
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Update status',
                              suffixIcon: _busyId == o.id
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : null,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                            items: _orderStatuses
                                .map(
                                  (st) => DropdownMenuItem(
                                    value: st,
                                    child: Text(
                                      statusLabel(st),
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _busyId == o.id
                                ? null
                                : (val) {
                                    if (val != null && val != o.status) {
                                      _updateStatus(o, val);
                                    }
                                  },
                          ),
                        ),
                        if (o.paymentStatus != 'paid') ...[
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: _busyId == o.id
                                ? null
                                : () => _markPaid(o),
                            child: const Text('Mark paid'),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: () => launchUrl(
                            Uri(scheme: 'tel', path: o.customerPhone),
                          ),
                          icon: const Icon(Icons.phone_outlined, size: 16),
                          label: const Text('Call'),
                        ),
                        TextButton.icon(
                          onPressed: () => launchUrl(
                            Uri.parse(
                              'https://wa.me/${_whatsAppPhone(o.customerPhone)}?text=${Uri.encodeComponent('Hello ${o.customerName}, update on your AMAL order ${o.reference}:')}',
                            ),
                            mode: LaunchMode.externalApplication,
                          ),
                          icon: const Icon(Icons.chat_outlined, size: 16),
                          label: const Text('WhatsApp'),
                        ),
                        TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  OrderDetailScreen(reference: o.reference),
                            ),
                          ),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: const Text('Details'),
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
