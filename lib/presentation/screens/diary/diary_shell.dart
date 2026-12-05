import 'dart:async';

import 'package:app/core/clients/secure_storage.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/navigation/router.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'hydration.dart';
import 'reminders.dart';

/// Keeps a single [DiaryScope] mounted above the root router for the entire app
/// lifecycle, overlays a non-invasive notification bell right next to Seniru's
/// untouched Settings icon in the root header, and surfaces live reminder popups.
class DiaryHost extends StatefulWidget {
  const DiaryHost({super.key, required this.child});

  final Widget child;

  @override
  State<DiaryHost> createState() => _DiaryHostState();
}

class _DiaryHostState extends State<DiaryHost> {
  static final AthleteDiary _emptyDiary = AthleteDiary((_) async {});

  AthleteDiary _diary = _emptyDiary;
  String? _loadedToken;
  Future<void>? _inFlight;
  bool _loading = false;
  Object? _error;
  Timer? _reminderClock;
  final Set<String> _dismissedPopups = {};

  @override
  void initState() {
    super.initState();
    appRouter.routerDelegate.addListener(_onRouteChanged);
    _reminderClock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncForCurrentRoute());
  }

  @override
  void dispose() {
    _reminderClock?.cancel();
    appRouter.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    if (mounted) setState(() {});
    _syncForCurrentRoute();
  }

  bool _isPublicLocation(String location) =>
      location == '/loading' ||
      location == '/signin' ||
      location == '/signup' ||
      location == '/components';

  bool _isRootTabLocation(String location) =>
      location == '/app' ||
      location == '/app/train' ||
      location == '/app/recovery' ||
      location == '/app/profile';

  String _currentLocation() {
    final config = appRouter.routerDelegate.currentConfiguration;
    if (config.isEmpty) return '/loading';
    return config.uri.path;
  }

  Future<void> _syncForCurrentRoute() async {
    final location = _currentLocation();
    if (_isPublicLocation(location)) {
      String? token;
      try {
        token = await SecureStorage.instance.getToken();
      } catch (_) {
        token = null;
      }
      if (token == null && (_loadedToken != null || _error != null)) {
        if (!mounted) return;
        setState(() {
          _diary = _emptyDiary;
          _loadedToken = null;
          _error = null;
          _loading = false;
          _dismissedPopups.clear();
        });
      }
      return;
    }

    await _ensureLoaded();
  }

  Future<void> _ensureLoaded({bool force = false}) async {
    if (_inFlight != null) return _inFlight;
    final task = _loadDiary(force: force);
    _inFlight = task;
    try {
      await task;
    } finally {
      if (identical(_inFlight, task)) {
        _inFlight = null;
      }
    }
  }

  Future<void> _loadDiary({bool force = false}) async {
    String? token;
    try {
      token = await SecureStorage.instance.getToken();
    } catch (_) {
      token = null;
    }
    if (token == null) {
      if (!mounted) return;
      setState(() {
        _diary = _emptyDiary;
        _loadedToken = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    if (!force && token == _loadedToken && _error == null) {
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final opened = await AthleteDiary.open();
      if (!mounted) return;
      setState(() {
        _diary = opened;
        _loadedToken = token;
        _loading = false;
        _error = null;
      });
    } on FormatException {
      await SecureStorage.instance.removeToken();
      if (!mounted) return;
      setState(() {
        _diary = _emptyDiary;
        _loadedToken = null;
        _loading = false;
        _error = null;
      });
      appRouter.go('/signin');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  Future<void> _signInAgain() async {
    await SecureStorage.instance.removeToken();
    if (!mounted) return;
    setState(() {
      _diary = _emptyDiary;
      _loadedToken = null;
      _loading = false;
      _error = null;
    });
    appRouter.go('/signin');
  }

  Entry? _duePopupReminder() {
    if (_loadedToken == null) return null;
    final now = DateTime.now();
    for (final r in _diary.entries('reminders')) {
      if (r['status'] != 'Pending') continue;
      final id = r['id']?.toString() ?? '';
      if (id.isEmpty || _dismissedPopups.contains(id)) continue;
      final t = DateTime.tryParse(r['time']?.toString() ?? '')?.toLocal();
      if (t == null) continue;
      final diffMin = t.difference(now).inMinutes;
      if (diffMin >= -20 && diffMin <= 15) {
        return r;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final location = _currentLocation();
    final onAuthenticatedRoute = !_isPublicLocation(location);
    final showBell =
        !kIsWeb && _isRootTabLocation(location) && _loadedToken != null;
    final showLoading =
        onAuthenticatedRoute && _loading && _loadedToken == null;
    final showError = onAuthenticatedRoute && _error != null;

    return DiaryScope(
      diary: _diary,
      child: AnimatedBuilder(
        animation: _diary,
        builder: (context, _) {
          final pendingCount = _diary
              .entries('reminders')
              .where((r) => r['status'] == 'Pending')
              .length;
          final dueReminder = onAuthenticatedRoute ? _duePopupReminder() : null;
          final topInset = MediaQuery.paddingOf(context).top;

          return Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: AppColor.background,
            body: Stack(
              fit: StackFit.expand,
              children: [
                widget.child,

                // Non-invasive Bell icon overlaid next to Seniru's untouched Settings icon
                if (showBell && !showLoading && !showError)
                  Positioned(
                    top: topInset + 13,
                    right: 54,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          final navCtx = appRouter
                              .routerDelegate
                              .navigatorKey
                              .currentContext;
                          if (navCtx != null) {
                            openNotificationsPopup(navCtx);
                          } else {
                            appRouter.push('/app/notifications');
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                Icons.notifications_rounded,
                                color: AppColor.fonts.primary,
                                size: 24,
                              ),
                              if (pendingCount > 0)
                                Positioned(
                                  right: -3,
                                  top: -3,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xffe74c3c),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      pendingCount > 9 ? '9+' : '$pendingCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Live in-app reminder popup toast when a pending reminder is due
                if (dueReminder != null && !showLoading && !showError)
                  Positioned(
                    top: topInset + 64,
                    left: 14,
                    right: 14,
                    child: Material(
                      color: AppColor.secondary,
                      elevation: 10,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColor.primary,
                            width: 1.4,
                          ),
                        ),
                        child: Row(
                          spacing: 10,
                          children: [
                            Icon(
                              dueReminder['kind'] == 'Food'
                                  ? Icons.restaurant_rounded
                                  : Icons.water_drop_rounded,
                              color: AppColor.primary,
                              size: 22,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                spacing: 2,
                                children: [
                                  const Text(
                                    'Reminder',
                                    style: TextStyle(
                                      color: Color(0xff7ec8ff),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    dueReminder['text']?.toString() ?? '',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                final id = dueReminder['id']?.toString() ?? '';
                                setState(() => _dismissedPopups.add(id));
                                final navCtx = appRouter
                                    .routerDelegate
                                    .navigatorKey
                                    .currentContext;
                                if (dueReminder['kind'] == 'Hydration' &&
                                    navCtx != null) {
                                  quickDrink(navCtx);
                                } else if (dueReminder['kind'] == 'Sleep') {
                                  appRouter.push('/app/sleep');
                                } else {
                                  appRouter.push('/app/add-food');
                                }
                              },
                              child: const Text('Take'),
                            ),
                            GestureDetector(
                              onTap: () {
                                final id = dueReminder['id']?.toString() ?? '';
                                setState(() => _dismissedPopups.add(id));
                              },
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColor.fonts.secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                if (showLoading)
                  const ColoredBox(
                    color: AppColor.background,
                    child: Center(
                      child: CircularProgressIndicator(color: AppColor.primary),
                    ),
                  ),
                if (showError)
                  ColoredBox(
                    color: AppColor.background,
                    child: SafeArea(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 12,
                            children: [
                              SecondaryHeading(
                                text: 'Could not load your diary',
                              ),
                              Text(
                                'Check your connection and try again.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColor.fonts.secondary,
                                ),
                              ),
                              Button(
                                text: 'Try again',
                                onTap: () => _ensureLoaded(force: true),
                              ),
                              Button(
                                text: 'Sign in again',
                                variant: ButtonVariant.secondary,
                                onTap: _signInAgain,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
