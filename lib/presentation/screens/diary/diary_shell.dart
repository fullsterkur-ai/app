import 'package:app/core/clients/secure_storage.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/navigation/router.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'reminders.dart';

/// Keeps a single [DiaryScope] mounted above the root router for the entire app
/// lifecycle, overlays a non-invasive notification bell right next to Seniru's
/// Settings icon in the root header. Reminders open only when the bell is tapped.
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

  @override
  void initState() {
    super.initState();
    appRouter.routerDelegate.addListener(_onRouteChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncForCurrentRoute());
  }

  @override
  void dispose() {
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
          final muted = _diary.data['remindersMuted'] == true;
          final hasPending =
              !muted &&
              _diary.entries('reminders').any((r) {
                final time = DateTime.tryParse(r['time']?.toString() ?? '');
                final end = DateTime.tryParse(r['windowEnd']?.toString() ?? '');
                final now = DateTime.now();
                return r['status'] == 'Pending' &&
                    time != null &&
                    !time.isAfter(now) &&
                    (end == null || end.isAfter(now));
              });
          final topInset = MediaQuery.paddingOf(context).top;

          return Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: AppColor.background,
            body: Stack(
              fit: StackFit.expand,
              children: [
                widget.child,

                // Calm Bell icon overlaid next to Seniru's untouched Settings icon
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
                                muted
                                    ? Icons.notifications_off_outlined
                                    : Icons.notifications_none_rounded,
                                color: AppColor.fonts.primary,
                                size: 24,
                              ),
                              if (hasPending)
                                Positioned(
                                  right: 1,
                                  top: 1,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xff52c4ff),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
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
