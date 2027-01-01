import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'package:gyawun/generated/l10n.dart';
import 'package:gyawun/services/network_status.dart';
import 'package:gyawun/themes/colors.dart';
import 'package:gyawun/utils/adaptive_widgets/buttons.dart';
import 'package:gyawun/utils/adaptive_widgets/icons.dart';

class InternetGuard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onConnectivityRestored;
  final Connectivity? connectivity;

  /// How often to check connectivity while offline. Null turns the timer off.
  final Duration? offlineRecheckInterval;

  const InternetGuard({
    super.key,
    required this.child,
    this.onConnectivityRestored,
    this.connectivity,
    this.offlineRecheckInterval = const Duration(seconds: 5),
  });

  @override
  State<InternetGuard> createState() => _InternetGuardState();
}

class _InternetGuardState extends State<InternetGuard>
    with WidgetsBindingObserver {
  late final Connectivity _connectivity;

  bool _isOnline = true;
  StreamSubscription? _subscription;
  Timer? _offlineRecheck;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectivity = widget.connectivity ?? Connectivity();
    _initConnectivity();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_retry());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _offlineRecheck?.cancel();
    _offlineRecheck = null;
    _subscription?.cancel();
    _subscription = null;
    super.dispose();
  }

  Future<void> _initConnectivity() async {
    try {
      // Initial check
      final result = await _connectivity.checkConnectivity();
      if (!mounted) return;
      _updateStatus(result);
      if (!mounted) return;

      // Listen for changes
      _subscription = _connectivity.onConnectivityChanged.listen(_updateStatus);
    } catch (_) {
      // Keep the app usable if the connectivity plugin is unavailable.
    }
  }

  void _updateStatus(dynamic value) {
    if (!mounted) return;
    final bool online = !_isOffline(value);
    if (online == _isOnline) return;

    final restored = online && !_isOnline;
    setState(() {
      _isOnline = online;
    });
    if (restored) {
      NetworkStatus.notifyReconnected();
      widget.onConnectivityRestored?.call();
    }
    _updateOfflineRecheck();
  }

  /// While the offline screen is visible, check again now and then in case
  /// the platform change stream misses the network return.
  void _updateOfflineRecheck() {
    final interval = widget.offlineRecheckInterval;
    if (interval == null || _isOnline) {
      _offlineRecheck?.cancel();
      _offlineRecheck = null;
      return;
    }
    _offlineRecheck ??= Timer.periodic(interval, (_) {
      unawaited(_retry());
    });
  }

  bool _isOffline(dynamic value) {
    if (value is ConnectivityResult) {
      return value == ConnectivityResult.none;
    }

    if (value is List<ConnectivityResult>) {
      return isOfflineResults(value);
    }

    return true;
  }

  Future<void> _retry() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _updateStatus(result);
    } catch (_) {
      // Ignore a failed check and keep the retry button available.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isOnline) {
      return widget.child;
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(AdaptiveIcons.wifi_off_rounded, size: 80, color: greyColor),
            const SizedBox(height: 20),
            Text(
              S.of(context).No_Internet_Connection,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            AdaptiveFilledButton(
              onPressed: () => context.go('/library/downloads'),
              child: Text(S.of(context).Go_To_Downloads),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: Text(S.of(context).Retry),
              onPressed: _retry,
            ),
          ],
        ),
      ),
    );
  }
}
