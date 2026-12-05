import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Tracks unread in-app order/payment alerts and subscribes to live Supabase
/// Realtime inserts on `public.notifications` for the signed-in user.
class AlertsState extends ChangeNotifier {
  AlertsState(SupabaseClient supabase) : _supabase = supabase {
    _authSub = supabase.auth.onAuthStateChange.listen((state) {
      _bindUser(state.session?.user.id);
    });
    _bindUser(supabase.auth.currentUser?.id);
  }

  /// Lightweight constructor for offline unit/widget tests.
  AlertsState.detached({int initialUnread = 0})
    : _supabase = null {
    _unreadCount = initialUnread;
  }

  final SupabaseClient? _supabase;
  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _channel;
  String? _userId;
  int _unreadCount = 0;
  String? _latestBannerTitle;
  String? _latestBannerBody;

  int get unreadCount => _unreadCount;
  String? get latestBannerTitle => _latestBannerTitle;
  String? get latestBannerBody => _latestBannerBody;

  void dismissBanner() {
    if (_latestBannerTitle == null && _latestBannerBody == null) return;
    _latestBannerTitle = null;
    _latestBannerBody = null;
    notifyListeners();
  }

  void _bindUser(String? userId) {
    if (_userId == userId) return;
    _userId = userId;
    _detachChannel();
    if (userId == null) {
      _unreadCount = 0;
      _latestBannerTitle = null;
      _latestBannerBody = null;
      notifyListeners();
      return;
    }
    unawaited(refresh());
    _subscribe(userId);
  }

  Future<void> refresh() async {
    final client = _supabase;
    final uid = _userId;
    if (client == null || uid == null) return;
    try {
      final rows = await client
          .from('notifications')
          .select('id')
          .eq('user_id', uid)
          .eq('is_read', false);
      if (_userId != uid) return;
      _unreadCount = (rows as List).length;
      notifyListeners();
    } catch (_) {
      // Non-fatal.
    }
  }

  void _subscribe(String userId) {
    final client = _supabase;
    if (client == null) return;
    try {
      _channel = client
          .channel('amal-alerts-$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'notifications',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) {
              final row = payload.newRecord;
              _unreadCount++;
              _latestBannerTitle = '${row['title'] ?? 'New AMAL update'}';
              _latestBannerBody = row['body'] as String?;
              notifyListeners();
            },
          )
          .subscribe();
    } catch (_) {
      // Realtime optional.
    }
  }

  void _detachChannel() {
    final ch = _channel;
    _channel = null;
    if (ch != null && _supabase != null) {
      unawaited(_supabase.removeChannel(ch));
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _detachChannel();
    super.dispose();
  }
}
