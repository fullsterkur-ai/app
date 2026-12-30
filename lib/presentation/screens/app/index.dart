import 'package:app/presentation/screens/app/home/widgets/hydration_card.dart';
import 'package:app/presentation/screens/app/home/widgets/mood_row.dart';
import 'package:app/presentation/screens/app/home/widgets/nutrition_card.dart';
import 'package:app/presentation/screens/app/home/widgets/sleep_card.dart';
import 'package:app/presentation/screens/app/home/widgets/train_card.dart';
import 'package:app/presentation/screens/app/home/widgets/weight_card.dart';
import 'package:app/presentation/screens/diary/common.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/clickable.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/loading.dart';
import 'package:app/services/periodization.service.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

Future<Map<String, dynamic>> _fetchProgramme() =>
    PeriodizationService().getActiveProgramme();

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.openDiary = AthleteDiary.open,
    this.fetchProgramme = _fetchProgramme,
  });

  final Future<AthleteDiary> Function() openDiary;
  final Future<Map<String, dynamic>> Function() fetchProgramme;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _programme = widget.fetchProgramme();
  AthleteDiary? _diary;
  bool _failed = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<AthleteDiary?> _load() async {
    try {
      final diary = await widget.openDiary();
      if (!mounted) return null;
      setState(() {
        _diary = diary;
        _failed = false;
      });
      return diary;
    } on FormatException {
      if (mounted) context.go('/signin');
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
    return null;
  }

  /// The diary screens open their own copy of the diary, so read it again when
  /// the athlete comes back.
  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) await _load();
  }

  /// A save writes the whole diary. Read the latest one first, so nothing that
  /// was logged on another screen is overwritten.
  Future<void> _change(Future<void> Function(AthleteDiary diary) edit) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final diary = await _load();
      if (!mounted) return;
      if (diary == null) {
        message(context, 'Could not load your diary. Please try again.');
        return;
      }
      await edit(diary);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListenableBuilder(
            listenable: Listenable.merge([_diary]),
            builder: (context, _) => _content(context),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final diary = _diary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: TertiaryHeading(text: 'How do you feel today?')),
            Semantics(
              button: true,
              label: 'Reminders',
              child: Clickable(
                onTap: () => _open('/app/notifications'),
                child: Icon(LucideIcons.bell, color: AppColor.fonts.primary),
              ),
            ),
          ],
        ),
        MoodRow(
          selected: diary?.mood(DateTime.now()),
          onSelect: diary == null || _busy
              ? null
              : (mood) => _change(
                  (diary) => save(
                    context,
                    () => diary.change(diary.moodPatch(DateTime.now(), mood)),
                  ),
                ),
        ),
        TertiaryHeading(text: 'Train'),
        TrainCard(programme: _programme),
        if (diary != null) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                Expanded(
                  child: SleepCard(
                    diary: diary,
                    onTap: () => _open('/app/sleep'),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      Expanded(
                        child: NutritionCard(
                          foods: diary.today('foods').length,
                          onTap: () => _open('/app/nutrition'),
                          onLog: () => _open('/app/add-food'),
                        ),
                      ),
                      Expanded(
                        child: HydrationCard(
                          ml: diary.fluidMl,
                          onTap: () => _open('/app/hydration'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          WeightCard(
            diary: diary,
            onLog: _busy
                ? null
                : () => _change((diary) => openWeightSheet(context, diary)),
          ),
        ] else if (_failed)
          AppContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                const Text('Could not load your diary.'),
                Button(
                  text: 'Try again',
                  variant: ButtonVariant.secondary,
                  onTap: () {
                    setState(() => _failed = false);
                    _load();
                  },
                ),
              ],
            ),
          )
        else
          Center(child: CircularLoadingWidget(radius: 14)),
      ],
    );
  }
}
