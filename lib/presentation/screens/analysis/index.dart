import 'package:app/core/constants/theme/colors.dart';
import 'package:app/models/media_metadata.dart';
import 'package:app/presentation/screens/analysis/widgets/loader.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:app/services/lift-analyzer.service.dart';
import 'package:app/utils/strings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

class LiftAnalysisScreen extends StatefulWidget {
  const LiftAnalysisScreen({super.key});

  @override
  State<StatefulWidget> createState() => _LiftAnalysisScreenState();
}

class _LiftAnalysisScreenState extends State<LiftAnalysisScreen> {
  dynamic _analysis = {};
  bool _started = false;
  bool _completed = false;
  bool _success = false;

  MediaMetadata? _metadata;

  MediaMetadata? getMetadataFromContext() {
    return GoRouterState.of(context).extra as MediaMetadata?;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final m = _metadata = getMetadataFromContext();
    if (m?.uuid == null || _started) return;
    _started = true;
    analyzeLift(m!).then(
      (_) => _poll(m.uuid!),
      onError: (error) => setState(() {
        _completed = true;
        _success = false;
      }),
    );
  }

  Future<void> _poll(String id) async {
    int retries = 5;
    while (mounted && retries > 0) {
      if (!mounted) return;
      final a = await getAnalysis(id);
      if (a == null) {
        retries--;
      } else {
        setState(() => _analysis = a);
        if (a['completed'] == true) {
          setState(() {
            _completed = true;
            _success = bool.tryParse(a['success']) ?? false;
          });
          return;
        }
      }
      await Future.delayed(const Duration(seconds: 2));
    }
    setState(() {
      _completed = true;
      _success = false;
    });
  }

  String _getAnalysisStatusMessage(String? status) {
    return switch (status) {
      'blob.download' => 'Retrieving the footage...',
      'analysis.start' => 'Starting the analysis...',
      'video.capture' => 'Reading the footage frame by frame...',
      'video.analysis' => 'Analyzing your movement...',
      'metrics.get' => 'Measuring your bar speed...',
      'metrics.calculate' => 'Calculating your results...',
      _ => 'Consulting specialists to analyze your lift...',
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_metadata == null ||
        _metadata?.uuid == null ||
        _metadata?.url == null) {
      return const Text('Invalid invocation');
    }
    if (!_completed) {
      return Padding(
        padding: const EdgeInsetsGeometry.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            PrimaryHeading(text: 'Analyzing...'),
            const AnalyzingLoader(),
            Column(
              spacing: 14,
              children: [
                Text(
                  _getAnalysisStatusMessage(_analysis['status']),
                  style: TextStyle(color: AppColor.fonts.secondary),
                ),
                CircularLoadingWidget(radius: 10),
              ],
            ),
          ],
        ),
      );
    }
    return _success
        ? Padding(
            padding: const EdgeInsetsGeometry.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,

              spacing: 28,
              children: (_analysis['results'] ?? {}).entries.map<Widget>((e) {
                final heading = e.key;
                final value = e.value;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    TertiaryHeading(
                      text: capitalizeFirstLetter(heading.toString()),
                    ),
                    Text(value.toString()),
                  ],
                );
              }).toList(),
            ),
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              SecondaryHeading(text: 'Uh oh, something went wrong!'),
              const Icon(
                LucideIcons.circle_x,
                color: AppColor.danger,
                size: 64,
              ),
              Column(
                spacing: 14,
                children: [
                  TertiaryHeading(text: 'Please try again later.'),
                  IntrinsicWidth(
                    child: Button(
                      text: 'Go back',
                      prefix: Icon(
                        LucideIcons.chevrons_left,
                        color: AppColor.fonts.primary,
                      ),
                      variant: ButtonVariant.secondary,
                      onTap: () => context.pop(),
                    ),
                  ),
                ],
              ),
            ],
          );
  }
}
