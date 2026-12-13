import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/brand.dart';
import '../state/auth_state.dart';
import '../state/setup_state.dart';
import '../theme/app_theme.dart';
import '../widgets/money_text.dart';
import 'admin/admin_dashboard_screen.dart';
import 'auth_screen.dart';
import 'shell_screen.dart';
import 'welcome_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, this.fromSettings = false});

  /// When true, completing setup pops back to the caller instead of replacing
  /// the entire root route.
  final bool fromSettings;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  static const _totalSteps = 4;

  int _step = 0;
  bool _saving = false;

  late String _role;
  late String _state;
  late String _deliveryMethod;
  late bool _orderAlerts;
  late bool _promoAlerts;
  late bool _whatsappAlerts;

  late final TextEditingController _cityController;
  late final TextEditingController _streetController;

  @override
  void initState() {
    super.initState();
    final setup = context.read<SetupState>();
    final auth = context.read<AuthController>();
    _role = auth.isAdmin ? 'admin' : setup.selectedRole;
    _state = setup.preferredState;
    _deliveryMethod = setup.preferredDeliveryMethod;
    _orderAlerts = setup.orderAlertsEnabled;
    _promoAlerts = setup.promoAlertsEnabled;
    _whatsappAlerts = setup.whatsappAlertsEnabled;
    _cityController = TextEditingController(text: setup.preferredCity);
    _streetController = TextEditingController(text: setup.preferredStreet);
  }

  @override
  void dispose() {
    _cityController.dispose();
    _streetController.dispose();
    super.dispose();
  }

  Future<void> _openAuth({bool signUp = false}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          initialMode: signUp ? AuthMode.signUp : AuthMode.signIn,
        ),
      ),
    );
    if (!mounted) return;
    final auth = context.read<AuthController>();
    if (auth.isAdmin) {
      setState(() => _role = 'admin');
    }
  }

  Future<void> _finish({bool openAdmin = false}) async {
    setState(() => _saving = true);
    try {
      final setup = context.read<SetupState>();
      final auth = context.read<AuthController>();
      await setup.savePreferences(
        selectedRole: _role,
        preferredState: _state,
        preferredCity: _cityController.text,
        preferredStreet: _streetController.text,
        preferredDeliveryMethod: _deliveryMethod,
        orderAlertsEnabled: _orderAlerts,
        promoAlertsEnabled: _promoAlerts,
        whatsappAlertsEnabled: _whatsappAlerts,
        completed: true,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(WelcomeScreen.seenKey, true);

      if (auth.isSignedIn && auth.userId != null && mounted) {
        SupabaseClient? supabase;
        try {
          supabase = context.read<SupabaseClient>();
        } catch (_) {
          supabase = null;
        }
        if (supabase != null) {
          await setup.syncToSupabase(
            supabase: supabase,
            userId: auth.userId!,
            fullName: auth.displayName,
            phone: auth.phone,
          );
        }
      }

      if (!mounted) return;
      if (openAdmin && auth.isAdmin) {
        if (widget.fromSettings) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
          );
        } else {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const ShellScreen()),
            (_) => false,
          );
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
          );
        }
        return;
      }

      if (widget.fromSettings) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('AMAL app setup saved.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const ShellScreen()),
          (_) => false,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  double get _liveFee => AmalBrand.deliveryFee(
    method: _deliveryMethod,
    state: _state,
    city: _cityController.text,
  );

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final titles = const [
      'Account & role',
      'Delivery location',
      'Alerts & updates',
      'Ready to go',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('AMAL App Setup'),
        actions: [
          if (!widget.fromSettings && _step < _totalSteps - 1)
            TextButton(
              onPressed: _saving ? null : () => _finish(),
              child: const Text('Skip'),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Step ${_step + 1} of $_totalSteps',
                        style: const TextStyle(
                          color: AmalColors.navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        titles[_step],
                        style: const TextStyle(
                          color: AmalColors.muted,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: (_step + 1) / _totalSteps,
                      minHeight: 6,
                      backgroundColor: const Color(0xFFE4E9F2),
                      color: AmalColors.navy,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: switch (_step) {
                  0 => _buildRoleStep(auth),
                  1 => _buildLocationStep(),
                  2 => _buildAlertsStep(),
                  _ => _buildReadyStep(auth),
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE8ECF3))),
              ),
              child: Row(
                children: [
                  if (_step > 0) ...[
                    OutlinedButton(
                      onPressed: _saving ? null : () => setState(() => _step--),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: _step < _totalSteps - 1
                        ? ElevatedButton(
                            onPressed: _saving
                                ? null
                                : () => setState(() => _step++),
                            child: const Text('Continue'),
                          )
                        : ElevatedButton.icon(
                            onPressed: _saving
                                ? null
                                : () => _finish(openAdmin: auth.isAdmin),
                            icon: _saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    auth.isAdmin
                                        ? Icons.admin_panel_settings_outlined
                                        : Icons.check_circle_outline,
                                  ),
                            label: Text(
                              auth.isAdmin
                                  ? 'Finish & open Admin'
                                  : 'Complete setup',
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleStep(AuthController auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'How will you use AMAL?',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const Text(
          'Choose your primary workflow. You can switch or sign in anytime from Account.',
          style: TextStyle(color: AmalColors.muted, height: 1.45),
        ),
        const SizedBox(height: 18),
        _RoleOptionCard(
          icon: Icons.shopping_bag_outlined,
          title: 'Shop on AMAL',
          subtitle: 'Browse products, save addresses, pay with Paystack or COD.',
          selected: _role == 'shopper',
          onTap: () => setState(() => _role = 'shopper'),
        ),
        const SizedBox(height: 10),
        _RoleOptionCard(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Manage Store (Admin)',
          subtitle:
              'Manage orders, inventory, categories, promotions, sellers and settings.',
          selected: _role == 'admin',
          onTap: () => setState(() => _role = 'admin'),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8ECF3)),
          ),
          child: auth.isSignedIn
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AmalColors.navy,
                          child: Text(
                            (auth.displayName ?? 'A')
                                .substring(0, 1)
                                .toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auth.displayName ?? 'AMAL user',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                auth.email ?? '',
                                style: const TextStyle(
                                  color: AmalColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (auth.isAdmin)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AmalColors.gold.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Admin',
                              style: TextStyle(
                                color: AmalColors.navyDeep,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (_role == 'admin' && !auth.isAdmin) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'This account does not have administrator permissions. Sign in with an AMAL admin account to unlock the Admin Dashboard.',
                        style: TextStyle(
                          color: AmalColors.danger,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _role == 'admin'
                          ? 'Sign in with your AMAL admin account'
                          : 'Sign in for faster checkout & tracking',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _role == 'admin'
                          ? 'Admin tools verify your administrator access before showing store data.'
                          : 'Optional for browsing — you can also continue as a guest.',
                      style: const TextStyle(
                        color: AmalColors.muted,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _openAuth(),
                            icon: const Icon(Icons.login, size: 18),
                            label: const Text('Sign in'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _openAuth(signUp: true),
                            child: const Text('Create account'),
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

  Widget _buildLocationStep() {
    final fee = _liveFee;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Set your default delivery area',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const Text(
          'We use this to calculate shipping rates and pre-fill checkout.',
          style: TextStyle(color: AmalColors.muted, height: 1.45),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          key: ValueKey('setup-state-$_state'),
          initialValue: _state,
          decoration: const InputDecoration(
            labelText: 'State',
            prefixIcon: Icon(Icons.map_outlined),
          ),
          items: AmalBrand.nigerianStates
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _state = value);
          },
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _cityController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'City / Town',
            hintText: 'e.g. Jimeta, Yola North, Abuja',
            prefixIcon: Icon(Icons.location_city_outlined),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        const Text(
          'Free delivery zones (Adamawa)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AmalColors.muted,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: AmalBrand.freeDeliveryZones.map((zone) {
            final selected =
                _state == 'Adamawa' &&
                _cityController.text.trim().toLowerCase() == zone.toLowerCase();
            return ChoiceChip(
              label: Text(zone),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  _state = 'Adamawa';
                  _cityController.text = zone;
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _streetController,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Street address (optional)',
            hintText: 'Saved as your default address when signed in',
            prefixIcon: Icon(Icons.home_outlined),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Preferred delivery method',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
        ),
        const SizedBox(height: 8),
        for (final method in AmalBrand.deliveryMethods)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _deliveryMethod = method.id),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _deliveryMethod == method.id
                        ? AmalColors.navy
                        : const Color(0xFFE8ECF3),
                    width: _deliveryMethod == method.id ? 1.6 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _deliveryMethod == method.id
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: AmalColors.navy,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            method.label,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${method.description} · ${method.eta}',
                            style: const TextStyle(
                              color: AmalColors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: fee == 0
                ? const Color(0xFFE8F8EF)
                : const Color(0xFFF0F4FA),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                fee == 0
                    ? Icons.verified_outlined
                    : Icons.local_shipping_outlined,
                color: fee == 0 ? AmalColors.success : AmalColors.navy,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  fee == 0
                      ? 'Free delivery unlocked for this selection!'
                      : 'Estimated delivery fee: ${formatNaira(fee)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: fee == 0 ? AmalColors.success : AmalColors.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAlertsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Notification preferences',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        const Text(
          'Choose which updates AMAL sends you about orders, restocks and flash sales.',
          style: TextStyle(color: AmalColors.muted, height: 1.45),
        ),
        const SizedBox(height: 16),
        _ToggleTile(
          icon: Icons.receipt_long_outlined,
          title: 'Order & delivery updates',
          subtitle: 'Payment confirmations, dispatch and delivery milestones.',
          value: _orderAlerts,
          onChanged: (v) => setState(() => _orderAlerts = v),
        ),
        const SizedBox(height: 10),
        _ToggleTile(
          icon: Icons.bolt_outlined,
          title: 'New arrivals & flash sales',
          subtitle: 'Be first to see deals and seasonal promotions.',
          value: _promoAlerts,
          onChanged: (v) => setState(() => _promoAlerts = v),
        ),
        const SizedBox(height: 10),
        _ToggleTile(
          icon: Icons.chat_outlined,
          title: 'WhatsApp updates',
          subtitle: 'Allow AMAL to reach you on WhatsApp for order support.',
          value: _whatsappAlerts,
          onChanged: (v) => setState(() => _whatsappAlerts = v),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8ECF3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AMAL Jimeta Storefronts',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              for (final office in AmalBrand.offices)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${office.label}: ${office.address}',
                    style: const TextStyle(
                      color: AmalColors.muted,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReadyStep(AuthController auth) {
    final fee = _liveFee;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [AmalColors.navyDeep, AmalColors.navy],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.verified_rounded,
                color: AmalColors.goldSoft,
                size: 36,
              ),
              const SizedBox(height: 12),
              Text(
                auth.isAdmin
                    ? 'Admin workspace ready'
                    : 'Your AMAL app is ready',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                auth.isAdmin
                    ? 'You can manage orders, products, categories, promotions, sellers and store settings right from your phone.'
                    : 'Everything is configured for fast shopping and tracked delivery.',
                style: const TextStyle(
                  color: AmalColors.goldSoft,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _SummaryRow(
          label: 'Account',
          value: auth.isSignedIn
              ? '${auth.displayName ?? auth.email}${auth.isAdmin ? ' (Admin)' : ''}'
              : 'Guest shopper',
        ),
        _SummaryRow(
          label: 'Delivery area',
          value: _cityController.text.trim().isEmpty
              ? _state
              : '${_cityController.text.trim()}, $_state',
        ),
        _SummaryRow(
          label: 'Estimated shipping',
          value: fee == 0 ? 'Free' : formatNaira(fee),
        ),
        _SummaryRow(
          label: 'Alerts',
          value: [
            if (_orderAlerts) 'Orders',
            if (_promoAlerts) 'Deals',
            if (_whatsappAlerts) 'WhatsApp',
          ].join(', ').ifEmpty('Muted'),
        ),
        if (auth.isAdmin) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _saving ? null : () => _finish(openAdmin: false),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Go to Shop instead'),
            ),
          ),
        ],
      ],
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF3F6FC) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AmalColors.navy : const Color(0xFFE8ECF3),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected
                    ? AmalColors.navy
                    : AmalColors.navy.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : AmalColors.navy,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AmalColors.muted,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.circle_outlined,
              color: selected ? AmalColors.navy : const Color(0xFFCBD4E1),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8ECF3)),
      ),
      child: SwitchListTile(
        secondary: Icon(icon, color: AmalColors.navy),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: AmalColors.muted, fontSize: 12),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8ECF3)),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AmalColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}
