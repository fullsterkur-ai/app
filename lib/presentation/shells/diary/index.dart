import 'package:app/core/clients/secure_storage.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/navigation/router.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/services/athlete_diary.dart';
import 'package:flutter/material.dart';

/// Loads the athlete diary for a diary feature screen and exposes it through a
/// [DiaryScope] to [child].
///
/// It is mounted only on the diary routes that actually need the diary (the
/// sleep screens), never above the root router, so opening any other part of
/// the app does not touch the diary and a slow or failed load affects only this
/// feature. The loading spinner and the error/retry view are rendered inside
/// this subtree — they replace the feature screen's own content, not the whole
/// app — so the rest of the app stays usable offline.
class DiaryHost extends StatefulWidget {
  const DiaryHost({super.key, required this.child});

  final Widget child;

  @override
  State<DiaryHost> createState() => _DiaryHostState();
}

class _DiaryHostState extends State<DiaryHost> {
  AthleteDiary? _diary;
  Future<void>? _inFlight;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_inFlight != null) return _inFlight;
    final task = _loadDiary();
    _inFlight = task;
    try {
      await task;
    } finally {
      if (identical(_inFlight, task)) _inFlight = null;
    }
  }

  Future<void> _loadDiary() async {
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
        _loading = false;
        _error = null;
      });
    } on FormatException {
      // Session expired: drop the token and send the athlete back to sign in.
      await SecureStorage.instance.removeToken();
      if (!mounted) return;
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
    appRouter.go('/signin');
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return ColoredBox(
        color: AppColor.background,
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  SecondaryHeading(text: 'Could not load your diary'),
                  Text(
                    'Check your connection and try again.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColor.fonts.secondary),
                  ),
                  Button(text: 'Try again', onTap: () => _load()),
                  Button(
                    text: 'Sign in again',
                    variant: ButtonVariant.secondary,
                    onTap: () => _signInAgain(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final diary = _diary;
    if (diary == null || _loading) {
      return const ColoredBox(
        color: AppColor.background,
        child: Center(
          child: CircularProgressIndicator(color: AppColor.primary),
        ),
      );
    }

    return DiaryScope(diary: diary, child: widget.child);
  }
}
