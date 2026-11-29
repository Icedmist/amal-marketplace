import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/admin_models.dart';
import '../../services/admin_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/money_text.dart';
import 'admin_widgets.dart';

class AdminPromotionsTab extends StatefulWidget {
  const AdminPromotionsTab({super.key});

  @override
  State<AdminPromotionsTab> createState() => _AdminPromotionsTabState();
}

class _AdminPromotionsTabState extends State<AdminPromotionsTab> {
  int _section = 0; // 0 = Coupons, 1 = Banners, 2 = Flash sales
  List<AdminCoupon>? _coupons;
  List<AdminBanner>? _banners;
  List<AdminFlashSale>? _flashSales;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final service = context.read<AdminService>();
      final results = await Future.wait<dynamic>([
        service.fetchCoupons(),
        service.fetchBanners(),
        service.fetchFlashSales(),
      ]);
      if (!mounted) return;
      setState(() {
        _coupons = results[0] as List<AdminCoupon>;
        _banners = results[1] as List<AdminBanner>;
        _flashSales = results[2] as List<AdminFlashSale>;
        _error = null;
      });
    } on AdminServiceException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load promotions.');
    }
  }

  Future<void> _createCoupon() async {
    final codeCtrl = TextEditingController();
    final valueCtrl = TextEditingController(text: '10');
    final minCtrl = TextEditingController(text: '0');
    final limitCtrl = TextEditingController();
    String type = 'percent';
    bool active = true;
    bool saving = false;

    final created = await showModalBottomSheet<bool>(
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
                const Text(
                  'New coupon',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Coupon code *',
                    hintText: 'AMAL10',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Discount type'),
                  items: const [
                    DropdownMenuItem(
                      value: 'percent',
                      child: Text('Percentage off (%)'),
                    ),
                    DropdownMenuItem(
                      value: 'amount',
                      child: Text('Fixed amount off (₦)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setSheet(() => type = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: valueCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: type == 'percent'
                        ? 'Percent off (1–100) *'
                        : 'Amount off (₦) *',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: minCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Min order (₦)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: limitCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Usage limit',
                          hintText: 'Unlimited',
                        ),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active immediately'),
                  value: active,
                  onChanged: (v) => setSheet(() => active = v),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final code = codeCtrl.text.trim().toUpperCase();
                          final val = double.tryParse(valueCtrl.text.trim());
                          if (code.isEmpty || val == null || val <= 0) {
                            showAdminSnack(
                              context,
                              'Enter a valid code and discount value.',
                              error: true,
                            );
                            return;
                          }
                          if (type == 'percent' && val > 100) {
                            showAdminSnack(
                              context,
                              'Percentage cannot exceed 100%.',
                              error: true,
                            );
                            return;
                          }
                          setSheet(() => saving = true);
                          try {
                            await context.read<AdminService>().createCoupon(
                              code: code,
                              percentOff: type == 'percent' ? val.round() : null,
                              amountOff: type == 'amount' ? val : null,
                              minOrder:
                                  double.tryParse(minCtrl.text.trim()) ?? 0,
                              usageLimit: int.tryParse(limitCtrl.text.trim()),
                              isActive: active,
                            );
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop(true);
                            }
                          } on AdminServiceException catch (e) {
                            if (mounted) {
                              showAdminSnack(context, e.message, error: true);
                            }
                            setSheet(() => saving = false);
                          }
                        },
                  child: const Text('Create coupon'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    codeCtrl.dispose();
    valueCtrl.dispose();
    minCtrl.dispose();
    limitCtrl.dispose();
    if (created == true && mounted) {
      showAdminSnack(context, 'Coupon created.');
      await _load();
    }
  }

  Future<void> _createBanner() async {
    final titleCtrl = TextEditingController();
    final subCtrl = TextEditingController();
    final imgCtrl = TextEditingController();
    final linkCtrl = TextEditingController(text: '/shop');
    final orderCtrl = TextEditingController(
      text: '${(_banners?.length ?? 0)}',
    );
    bool active = true;
    bool saving = false;

    final created = await showModalBottomSheet<bool>(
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
                const Text(
                  'New homepage banner',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subCtrl,
                  decoration: const InputDecoration(labelText: 'Subtitle'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: imgCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Image URL',
                    hintText: 'https://…',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: linkCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Link URL',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 96,
                      child: TextField(
                        controller: orderCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Order'),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show on homepage'),
                  value: active,
                  onChanged: (v) => setSheet(() => active = v),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (titleCtrl.text.trim().isEmpty) {
                            showAdminSnack(
                              context,
                              'Enter a banner title.',
                              error: true,
                            );
                            return;
                          }
                          setSheet(() => saving = true);
                          try {
                            await context.read<AdminService>().createBanner(
                              title: titleCtrl.text.trim(),
                              subtitle: subCtrl.text.trim(),
                              imageUrl: imgCtrl.text.trim(),
                              linkUrl: linkCtrl.text.trim(),
                              sortOrder:
                                  int.tryParse(orderCtrl.text.trim()) ?? 0,
                              isActive: active,
                            );
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop(true);
                            }
                          } on AdminServiceException catch (e) {
                            if (mounted) {
                              showAdminSnack(context, e.message, error: true);
                            }
                            setSheet(() => saving = false);
                          }
                        },
                  child: const Text('Create banner'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    titleCtrl.dispose();
    subCtrl.dispose();
    imgCtrl.dispose();
    linkCtrl.dispose();
    orderCtrl.dispose();
    if (created == true && mounted) {
      showAdminSnack(context, 'Banner created.');
      await _load();
    }
  }

  Future<void> _createFlashSale() async {
    final titleCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '24');
    bool active = true;
    bool saving = false;

    final created = await showModalBottomSheet<bool>(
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'New flash sale',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Title *',
                  hintText: 'Weekend Flash Sale',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: hoursCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration (hours from now) *',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activate immediately'),
                value: active,
                onChanged: (v) => setSheet(() => active = v),
              ),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        final title = titleCtrl.text.trim();
                        final hours = int.tryParse(hoursCtrl.text.trim()) ?? 0;
                        if (title.isEmpty || hours <= 0) {
                          showAdminSnack(
                            context,
                            'Enter a title and duration in hours.',
                            error: true,
                          );
                          return;
                        }
                        setSheet(() => saving = true);
                        try {
                          final now = DateTime.now();
                          await context.read<AdminService>().createFlashSale(
                            title: title,
                            startsAt: now,
                            endsAt: now.add(Duration(hours: hours)),
                            isActive: active,
                          );
                          if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop(true);
                          }
                        } on AdminServiceException catch (e) {
                          if (mounted) {
                            showAdminSnack(context, e.message, error: true);
                          }
                          setSheet(() => saving = false);
                        }
                      },
                child: const Text('Create flash sale'),
              ),
            ],
          ),
        ),
      ),
    );

    titleCtrl.dispose();
    hoursCtrl.dispose();
    if (created == true && mounted) {
      showAdminSnack(context, 'Flash sale created.');
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_coupons == null && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _coupons == null) {
      return AdminEmptyView(
        icon: Icons.campaign_outlined,
        title: 'Promotions unavailable',
        message: _error!,
        actionLabel: 'Retry',
        onAction: _load,
      );
    }

    final fabLabel = switch (_section) {
      0 => 'New coupon',
      1 => 'New banner',
      _ => 'New flash sale',
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AmalColors.navy,
        foregroundColor: Colors.white,
        onPressed: () {
          if (_section == 0) _createCoupon();
          if (_section == 1) _createBanner();
          if (_section == 2) _createFlashSale();
        },
        icon: const Icon(Icons.add),
        label: Text(fabLabel),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Coupons')),
                ButtonSegment(value: 1, label: Text('Banners')),
                ButtonSegment(value: 2, label: Text('Flash sales')),
              ],
              selected: {_section},
              onSelectionChanged: (v) => setState(() => _section = v.first),
            ),
            const SizedBox(height: 14),
            if (_section == 0) _buildCoupons(),
            if (_section == 1) _buildBanners(),
            if (_section == 2) _buildFlashSales(),
          ],
        ),
      ),
    );
  }

  Widget _buildCoupons() {
    final items = _coupons ?? const <AdminCoupon>[];
    if (items.isEmpty) {
      return const AdminEmptyView(
        icon: Icons.confirmation_number_outlined,
        title: 'No coupons yet',
        message: 'Create a coupon code to offer percentage or fixed discounts.',
      );
    }
    return Column(
      children: [
        for (final c in items)
          AdminCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            c.code,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AdminBadge(
                            label: c.isExpired
                                ? 'Expired'
                                : c.isActive
                                ? 'Active'
                                : 'Inactive',
                            color: c.isActive && !c.isExpired
                                ? AmalColors.success
                                : AmalColors.muted,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${c.percentOff != null ? '${c.percentOff}% off' : formatNaira(c.amountOff ?? 0)} · '
                        'min ${formatNaira(c.minOrder)} · used ${c.usedCount}${c.usageLimit != null ? '/${c.usageLimit}' : ''}',
                        style: const TextStyle(
                          color: AmalColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    try {
                      await context.read<AdminService>().toggleCoupon(
                        c.id,
                        !c.isActive,
                      );
                      await _load();
                    } on AdminServiceException catch (e) {
                      if (mounted) {
                        showAdminSnack(context, e.message, error: true);
                      }
                    }
                  },
                  child: Text(c.isActive ? 'Disable' : 'Enable'),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AmalColors.danger,
                    size: 20,
                  ),
                  onPressed: () async {
                    final ok = await confirmAdminAction(
                      context,
                      title: 'Delete coupon ${c.code}?',
                      message: 'Shoppers will no longer be able to apply it.',
                      confirmLabel: 'Delete',
                      destructive: true,
                    );
                    if (!ok || !mounted) return;
                    try {
                      await context.read<AdminService>().deleteCoupon(c.id);
                      await _load();
                    } on AdminServiceException catch (e) {
                      if (mounted) {
                        showAdminSnack(context, e.message, error: true);
                      }
                    }
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBanners() {
    final items = _banners ?? const <AdminBanner>[];
    if (items.isEmpty) {
      return const AdminEmptyView(
        icon: Icons.photo_library_outlined,
        title: 'No banners yet',
        message: 'Create homepage banners to spotlight promotions.',
      );
    }
    return Column(
      children: [
        for (final b in items)
          AdminCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              b.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          AdminBadge(
                            label: b.isActive ? 'Visible' : 'Hidden',
                            color: b.isActive
                                ? AmalColors.success
                                : AmalColors.muted,
                          ),
                        ],
                      ),
                      if ((b.subtitle ?? '').isNotEmpty)
                        Text(
                          b.subtitle!,
                          style: const TextStyle(
                            color: AmalColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      Text(
                        'Order #${b.sortOrder}${b.linkUrl != null ? ' · ${b.linkUrl}' : ''}',
                        style: const TextStyle(
                          color: AmalColors.navy,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    try {
                      await context.read<AdminService>().toggleBanner(
                        b.id,
                        !b.isActive,
                      );
                      await _load();
                    } on AdminServiceException catch (e) {
                      if (mounted) {
                        showAdminSnack(context, e.message, error: true);
                      }
                    }
                  },
                  child: Text(b.isActive ? 'Hide' : 'Show'),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AmalColors.danger,
                    size: 20,
                  ),
                  onPressed: () async {
                    final ok = await confirmAdminAction(
                      context,
                      title: 'Delete banner?',
                      message: 'Delete "${b.title}"?',
                      confirmLabel: 'Delete',
                      destructive: true,
                    );
                    if (!ok || !mounted) return;
                    try {
                      await context.read<AdminService>().deleteBanner(b.id);
                      await _load();
                    } on AdminServiceException catch (e) {
                      if (mounted) {
                        showAdminSnack(context, e.message, error: true);
                      }
                    }
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildFlashSales() {
    final items = _flashSales ?? const <AdminFlashSale>[];
    if (items.isEmpty) {
      return const AdminEmptyView(
        icon: Icons.bolt_outlined,
        title: 'No flash sales yet',
        message: 'Create a timed flash sale window for discounted deals.',
      );
    }
    return Column(
      children: [
        for (final f in items)
          AdminCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              f.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          AdminBadge(
                            label: f.stateLabel,
                            color: statusBadgeColor(f.stateLabel),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateFormat('d MMM HH:mm').format(f.startsAt.toLocal())} → '
                        '${DateFormat('d MMM HH:mm').format(f.endsAt.toLocal())}',
                        style: const TextStyle(
                          color: AmalColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    try {
                      await context.read<AdminService>().toggleFlashSale(
                        f.id,
                        !f.isActive,
                      );
                      await _load();
                    } on AdminServiceException catch (e) {
                      if (mounted) {
                        showAdminSnack(context, e.message, error: true);
                      }
                    }
                  },
                  child: Text(f.isActive ? 'Disable' : 'Enable'),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AmalColors.danger,
                    size: 20,
                  ),
                  onPressed: () async {
                    final ok = await confirmAdminAction(
                      context,
                      title: 'Delete flash sale?',
                      message: 'Delete "${f.title}"?',
                      confirmLabel: 'Delete',
                      destructive: true,
                    );
                    if (!ok || !mounted) return;
                    try {
                      await context.read<AdminService>().deleteFlashSale(f.id);
                      await _load();
                    } on AdminServiceException catch (e) {
                      if (mounted) {
                        showAdminSnack(context, e.message, error: true);
                      }
                    }
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}
