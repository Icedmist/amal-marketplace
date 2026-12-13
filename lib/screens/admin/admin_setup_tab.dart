import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/brand.dart';
import '../../models/admin_models.dart';
import '../../services/admin_service.dart';
import '../../state/delivery_zones_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import '../setup_screen.dart';
import 'admin_widgets.dart';

class AdminSetupTab extends StatefulWidget {
  const AdminSetupTab({super.key, required this.onJumpToTab});

  final ValueChanged<int> onJumpToTab;

  @override
  State<AdminSetupTab> createState() => _AdminSetupTabState();
}

class _AdminSetupTabState extends State<AdminSetupTab> {
  AdminSetupBundle? _bundle;
  AdminNotificationSettings? _notifDraft;
  String? _error;
  bool _savingNotif = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bundle = await context.read<AdminService>().fetchSetupBundle();
      if (!mounted) return;
      setState(() {
        _bundle = bundle;
        _notifDraft = bundle.notificationSettings;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load store setup data.');
    }
  }

  Future<void> _saveNotifications(AdminNotificationSettings next) async {
    setState(() {
      _notifDraft = next;
      _savingNotif = true;
    });
    try {
      await context.read<AdminService>().saveNotificationSettings(next);
      if (!mounted) return;
      showAdminSnack(context, 'Notification settings saved.');
    } on AdminServiceException catch (e) {
      if (mounted) showAdminSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _savingNotif = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bundle == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _bundle == null) {
      return AdminEmptyView(
        icon: Icons.settings_outlined,
        title: 'Store setup unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final b = _bundle!;
    final notif = _notifDraft;
    final market = b.marketplaceSettings;

    final checklistItems = [
      (
        title: 'Catalog categories configured',
        subtitle: '${b.categoriesCount} active categor${b.categoriesCount == 1 ? 'y' : 'ies'}',
        done: b.categoriesCount > 0,
        tab: 3,
      ),
      (
        title: 'Published products live',
        subtitle: '${b.publishedProductsCount} published product${b.publishedProductsCount == 1 ? '' : 's'}',
        done: b.publishedProductsCount > 0,
        tab: 2,
      ),
      (
        title: 'Homepage banners active',
        subtitle: '${b.activeBannersCount} active banner${b.activeBannersCount == 1 ? '' : 's'}',
        done: b.activeBannersCount > 0,
        tab: 4,
      ),
      (
        title: 'Promotional coupons / flash sales',
        subtitle:
            '${b.activeCouponsCount} coupons · ${b.activeFlashSalesCount} flash sales',
        done: b.activeCouponsCount > 0 || b.activeFlashSalesCount > 0,
        tab: 4,
      ),
      (
        title: 'Seller applications reviewed',
        subtitle: b.pendingSellersCount == 0
            ? 'No pending seller applications'
            : '${b.pendingSellersCount} seller application(s) waiting',
        done: b.pendingSellersCount == 0,
        tab: 5,
      ),
      (
        title: 'Pending orders handled',
        subtitle: b.pendingOrdersCount == 0
            ? 'No pending orders right now'
            : '${b.pendingOrdersCount} pending order(s) to confirm',
        done: b.pendingOrdersCount == 0,
        tab: 1,
      ),
    ];

    final completedCount = checklistItems.where((i) => i.done).length;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.checklist_rounded,
                      color: AmalColors.navy,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Store Setup Checklist',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                    AdminBadge(
                      label: '$completedCount/${checklistItems.length} ready',
                      color: completedCount == checklistItems.length
                          ? AmalColors.success
                          : AmalColors.navy,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: completedCount / checklistItems.length,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFE4E9F2),
                    color: AmalColors.success,
                  ),
                ),
                const SizedBox(height: 10),
                for (final item in checklistItems)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    onTap: () => widget.onJumpToTab(item.tab),
                    leading: Icon(
                      item.done
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: item.done
                          ? AmalColors.success
                          : const Color(0xFFB4690E),
                    ),
                    title: Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      item.subtitle,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 18),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _AdminDeliveryAreasCard(),
          const SizedBox(height: 14),
          if (notif != null)
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: AmalColors.navy,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Notification Setup',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                      if (_savingNotif)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Email notifications'),
                    value: notif.emailEnabled,
                    onChanged: _savingNotif
                        ? null
                        : (v) => _saveNotifications(
                            notif.copyWith(emailEnabled: v),
                          ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('WhatsApp notifications'),
                    value: notif.whatsappEnabled,
                    onChanged: _savingNotif
                        ? null
                        : (v) => _saveNotifications(
                            notif.copyWith(whatsappEnabled: v),
                          ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('New-product alerts'),
                    value: notif.newProductEnabled,
                    onChanged: _savingNotif
                        ? null
                        : (v) => _saveNotifications(
                            notif.copyWith(newProductEnabled: v),
                          ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Promotional alerts'),
                    value: notif.promotionsEnabled,
                    onChanged: _savingNotif
                        ? null
                        : (v) => _saveNotifications(
                            notif.copyWith(promotionsEnabled: v),
                          ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    key: ValueKey('send-mode-${notif.sendMode}'),
                    initialValue: const ['immediate', 'daily', 'weekly']
                            .contains(notif.sendMode)
                        ? notif.sendMode
                        : 'immediate',
                    decoration: const InputDecoration(
                      labelText: 'Campaign sending mode',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'immediate',
                        child: Text('Send immediately'),
                      ),
                      DropdownMenuItem(
                        value: 'daily',
                        child: Text('Daily digest'),
                      ),
                      DropdownMenuItem(
                        value: 'weekly',
                        child: Text('Weekly digest'),
                      ),
                    ],
                    onChanged: _savingNotif
                        ? null
                        : (v) {
                            if (v != null) {
                              _saveNotifications(notif.copyWith(sendMode: v));
                            }
                          },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Batch window: ${notif.batchWindowMinutes} mins · Max ${notif.maxPerCustomerPerDay}/customer/day',
                    style: const TextStyle(
                      color: AmalColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (market != null)
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.tune_rounded, color: AmalColors.navy),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Marketplace Rules & Split',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => launchUrl(
                          Uri.parse('${AmalBrand.webAppUrl}/admin/settings'),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: const Text('Manage online'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _RuleRow(
                    label: 'AMAL commission',
                    value: '${market.commissionPercent.toStringAsFixed(1)}%',
                  ),
                  _RuleRow(
                    label: 'Seller share',
                    value:
                        '${(100 - market.commissionPercent).clamp(0, 100).toStringAsFixed(1)}%',
                  ),
                  _RuleRow(
                    label: 'Minimum withdrawal',
                    value: formatNaira(market.minimumWithdrawal),
                  ),
                  _RuleRow(
                    label: 'Settlement hold',
                    value: '${market.settlementHoldDays} days',
                  ),
                  _RuleRow(
                    label: 'Seller approval required',
                    value: market.sellerApprovalRequired ? 'Yes' : 'Auto-approve',
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          AdminCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFEAF1FB),
                child: Icon(Icons.rocket_launch_outlined, color: AmalColors.navy),
              ),
              title: const Text(
                'App Setup Wizard',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text(
                'Configure default delivery area, role and device preferences.',
                style: TextStyle(fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const SetupScreen(fromSettings: true),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recent Admin Activity',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
                const SizedBox(height: 6),
                if (b.auditLog.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No admin activity recorded yet.',
                      style: TextStyle(color: AmalColors.muted, fontSize: 12.5),
                    ),
                  )
                else
                  for (final entry in b.auditLog.take(15))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.prettyAction,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '${entry.actorEmail ?? 'System'} · ${entry.entity}',
                                  style: const TextStyle(
                                    color: AmalColors.muted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (entry.createdAt != null)
                            Text(
                              DateFormat(
                                'd MMM HH:mm',
                              ).format(entry.createdAt!.toLocal()),
                              style: const TextStyle(
                                color: AmalColors.muted,
                                fontSize: 11,
                              ),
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

class _RuleRow extends StatelessWidget {
  const _RuleRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(color: AmalColors.muted, fontSize: 13),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _AdminDeliveryAreasCard extends StatelessWidget {
  const _AdminDeliveryAreasCard();

  Future<void> _openAreaEditor(
    BuildContext context,
    DeliveryZonesState zones, [
    DeliveryArea? existing,
  ]) async {
    final areaCtrl = TextEditingController(text: existing?.areaName ?? '');
    final stdCtrl = TextEditingController(
      text: existing == null ? '0' : existing.standardFee.toStringAsFixed(0),
    );
    final expCtrl = TextEditingController(
      text: existing == null ? '1000' : existing.expressFee.toStringAsFixed(0),
    );
    String state = existing?.state ?? 'Adamawa';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add delivery area' : 'Edit delivery area',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: AmalBrand.nigerianStates.contains(state)
                      ? state
                      : 'Adamawa',
                  decoration: const InputDecoration(labelText: 'State'),
                  items: AmalBrand.nigerianStates
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheet(() => state = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: areaCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Area / City name *',
                    hintText: 'e.g. Jimeta, Yola North, Wuse',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stdCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Standard fee (₦)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: expCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Express fee (₦)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    final name = areaCtrl.text.trim();
                    if (name.isEmpty) {
                      showAdminSnack(
                        context,
                        'Enter an area or city name.',
                        error: true,
                      );
                      return;
                    }
                    final std = double.tryParse(stdCtrl.text.trim()) ?? 0;
                    final exp = double.tryParse(expCtrl.text.trim()) ?? 0;
                    await zones.upsertArea(
                      DeliveryArea(
                        id: existing?.id ??
                            'zone-${slugifyText('$state-$name')}',
                        state: state,
                        areaName: name,
                        standardFee: std < 0 ? 0 : std,
                        expressFee: exp < 0 ? 0 : exp,
                      ),
                    );
                    if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                    if (context.mounted) {
                      showAdminSnack(
                        context,
                        'Delivery fee saved for $name ($state).',
                      );
                    }
                  },
                  child: const Text('Save delivery area'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    areaCtrl.dispose();
    stdCtrl.dispose();
    expCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    DeliveryZonesState? zones;
    try {
      zones = context.watch<DeliveryZonesState>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_shipping_outlined,
                color: AmalColors.navy,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Delivery Areas & Fees',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15.5,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openAreaEditor(context, zones!),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Add'),
              ),
            ],
          ),
          const Text(
            'Checkout calculates delivery fees automatically from these locations.',
            style: TextStyle(color: AmalColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          for (final area in zones.areas)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                '${area.areaName} (${area.state})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Standard: ${area.isFreeStandard ? 'Free' : formatNaira(area.standardFee)} · '
                'Express: ${formatNaira(area.expressFee)}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit area',
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _openAreaEditor(context, zones!, area),
                  ),
                  IconButton(
                    tooltip: 'Remove area',
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AmalColors.danger,
                    ),
                    onPressed: () => zones!.deleteArea(area.id),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
