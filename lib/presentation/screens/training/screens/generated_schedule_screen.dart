import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:app/services/periodization.service.dart';
import 'package:app/utils/notifications.dart';
import 'package:go_router/go_router.dart';

class GeneratedScheduleScreen extends StatefulWidget {
  const GeneratedScheduleScreen({super.key, required this.schedule});

  final Map<String, dynamic> schedule;

  @override
  State<GeneratedScheduleScreen> createState() =>
      _GeneratedScheduleScreenState();
}

class _GeneratedScheduleScreenState extends State<GeneratedScheduleScreen> {
  int _selectedWeekIndex = 0;
  int _selectedDayIndex = 0;

  final PeriodizationService _periodizationService = PeriodizationService();

  bool _isAccepting = false;

  List<Map<String, dynamic>> get _weeks {
    final rawWeeks = widget.schedule['weeks'];

    if (rawWeeks is! List) return [];

    return rawWeeks
        .whereType<Map>()
        .map((week) => Map<String, dynamic>.from(week))
        .toList();
  }

  Map<String, dynamic>? get _currentWeek {
    if (_weeks.isEmpty) return null;
    return _weeks[_selectedWeekIndex];
  }

  List<Map<String, dynamic>> get _sessions {
    final rawSessions = _currentWeek?['sessions'];

    if (rawSessions is! List) return [];

    return rawSessions
        .whereType<Map>()
        .map((session) => Map<String, dynamic>.from(session))
        .toList();
  }

  Map<String, dynamic>? get _currentSession {
    if (_sessions.isEmpty) return null;
    if (_selectedDayIndex >= _sessions.length) return null;

    return _sessions[_selectedDayIndex];
  }

  Map<String, dynamic> get _programme {
    final raw = widget.schedule['programme'];

    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    return {};
  }

  Future<void> _acceptProgramme() async {
    if (_isAccepting) return;

    if (_weeks.isEmpty) {
      showNotification(
        context,
        title: 'This programme does not contain any training weeks.',
      );
      return;
    }

    setState(() {
      _isAccepting = true;
    });

    try {
      final result = await _periodizationService.acceptPlan(
        plan: widget.schedule,
      );

      if (!mounted) return;

      showNotification(
        context,
        title:
            result['message']?.toString() ??
            'Programme accepted and saved successfully.',
      );

      context.goNamed(
        'training',
        extra: {...widget.schedule, 'program_id': result['program_id']},
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isAccepting = false;
      });

      debugPrint('Accept programme error: $error');

      showNotification(
        context,
        title: 'Could not save the programme. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final week = _currentWeek;
    final session = _currentSession;

    return ColoredBox(
      color: AppColor.background,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildBackButton(),
          const SizedBox(height: 16),

          SecondaryHeading(text: 'Your Training Programme'),
          const SizedBox(height: 6),

          Text(
            'Your generated periodization schedule.',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),

          const SizedBox(height: 22),

          _buildProgrammeSummary(),

          const SizedBox(height: 24),

          SecondaryHeading(text: 'Weekly Schedule'),
          const SizedBox(height: 14),

          if (_weeks.isEmpty)
            _buildEmptyState()
          else ...[
            _buildWeekSelector(),

            const SizedBox(height: 20),

            _buildPhaseCard(week!),

            const SizedBox(height: 22),

            SecondaryHeading(text: 'Training Sessions'),
            const SizedBox(height: 12),

            _buildSessionSelector(),

            const SizedBox(height: 20),

            if (session != null)
              _buildSessionDetails(session)
            else
              _buildEmptyState(),
          ],

          const SizedBox(height: 24),

          _buildLimitations(),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: Button(
                  text: 'Reject',
                  variant: ButtonVariant.secondary,
                  onTap: () {
                    context.pop();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Button(
                  text: _isAccepting ? 'Saving...' : 'Accept Programme',
                  variant: ButtonVariant.primary,
                  onTap: _isAccepting ? () {} : _acceptProgramme,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildBackButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => context.pop(),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            LucideIcons.arrow_left,
            color: AppColor.fonts.primary,
            size: 22,
          ),
        ),
      ),
    );
  }

  Widget _buildProgrammeSummary() {
    final athlete = widget.schedule['athlete'];
    final goal = athlete is Map ? athlete['goal'] : null;
    final totalWeeks = _programme['total_weeks'] ?? _weeks.length;

    final completedWeeks = _programme['completed_weeks'];

    final completedCount = completedWeeks is List ? completedWeeks.length : 0;

    final totalSessions = _weeks.fold<int>(0, (total, week) {
      final sessions = week['sessions'];
      return total + (sessions is List ? sessions.length : 0);
    });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PROGRAMME OVERVIEW',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              _SummaryItem(label: 'Duration', value: '$totalWeeks weeks'),
              _SummaryItem(label: 'Sessions', value: '$totalSessions'),
              _SummaryItem(label: 'Completed', value: '$completedCount'),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            'Training goal: ${goal ?? 'Not specified'}',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekSelector() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _weeks.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = _selectedWeekIndex == index;

          final weekNumber = _weeks[index]['week'] ?? index + 1;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedWeekIndex = index;
                _selectedDayIndex = 0;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColor.primary : AppColor.secondary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Week $weekNumber',
                style: TextStyle(
                  color: selected
                      ? AppColor.background
                      : AppColor.fonts.primary,
                  fontSize: AppFont.normal,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPhaseCard(Map<String, dynamic> week) {
    final phase = week['phase'] ?? 'Training';
    final note = week['phase_note'] ?? '';
    final isDeload = week['is_deload'] == true;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('$phase Phase', style: _titleStyle)),
              if (isDeload) const _StatusTag(label: 'DELOAD'),
            ],
          ),
          if (note.toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              note.toString(),
              style: TextStyle(
                color: AppColor.fonts.secondary,
                fontSize: AppFont.normal,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSessionSelector() {
    return Column(
      children: List.generate(_sessions.length, (index) {
        final session = _sessions[index];
        final selected = _selectedDayIndex == index;
        final day = session['day'] ?? index + 1;

        final exercises = session['exercises'];
        final exerciseCount = exercises is List ? exercises.length : 0;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedDayIndex = index;
            });
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? AppColor.secondary : AppColor.background,
              border: Border.all(
                color: selected ? AppColor.primary : AppColor.secondary,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.dumbbell,
                  color: selected ? AppColor.primary : AppColor.fonts.secondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Training Day $day',
                        style: TextStyle(
                          color: AppColor.fonts.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$exerciseCount exercises',
                        style: TextStyle(
                          color: AppColor.fonts.secondary,
                          fontSize: AppFont.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? LucideIcons.chevron_down
                      : LucideIcons.chevron_right,
                  color: AppColor.fonts.secondary,
                  size: 18,
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSessionDetails(Map<String, dynamic> session) {
    final exercises = session['exercises'];

    final exerciseList = exercises is List
        ? exercises.whereType<Map>().toList()
        : [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Session ${session['day'] ?? _selectedDayIndex + 1}',
            style: _titleStyle,
          ),
          const SizedBox(height: 6),
          Text(
            '${exerciseList.length} prescribed exercises',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                flex: 5,
                child: Text('EXERCISE', style: _tableHeaderStyle),
              ),
              Expanded(flex: 1, child: Text('SETS', style: _tableHeaderStyle)),
              Expanded(flex: 1, child: Text('REPS', style: _tableHeaderStyle)),
            ],
          ),

          const SizedBox(height: 12),

          Container(height: 1, color: AppColor.background),

          ...exerciseList.map((exercise) {
            final name = exercise['exercise_name'] ?? 'Exercise';

            final sets = exercise['sets'] ?? '-';
            final reps = exercise['reps'] ?? '-';
            final load = exercise['load_kg'];

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          name.toString(),
                          style: TextStyle(
                            color: AppColor.fonts.primary,
                            fontSize: AppFont.normal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(sets.toString(), style: _valueStyle),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(reps.toString(), style: _valueStyle),
                      ),
                    ],
                  ),
                  if (load != null) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Prescribed load: $load kg',
                        style: TextStyle(
                          color: AppColor.fonts.secondary,
                          fontSize: AppFont.normal,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(height: 1, color: AppColor.background),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLimitations() {
    final limitations = widget.schedule['limitations'];

    if (limitations is! List || limitations.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Programme notes', style: _titleStyle),
          const SizedBox(height: 10),
          ...limitations.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '• $item',
                style: TextStyle(
                  color: AppColor.fonts.secondary,
                  fontSize: AppFont.normal,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'No schedule information is available.',
        style: TextStyle(
          color: AppColor.fonts.secondary,
          fontSize: AppFont.normal,
        ),
      ),
    );
  }

  TextStyle get _tableHeaderStyle => TextStyle(
    color: AppColor.fonts.secondary,
    fontSize: 10,
    fontWeight: FontWeight.bold,
  );

  TextStyle get _valueStyle =>
      TextStyle(color: AppColor.fonts.primary, fontSize: AppFont.normal);

  TextStyle get _titleStyle => TextStyle(
    color: AppColor.fonts.primary,
    fontSize: AppFont.header.secondary,
    fontWeight: FontWeight.bold,
  );
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontWeight: FontWeight.bold,
              fontSize: AppFont.header.secondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(color: AppColor.fonts.secondary, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: AppColor.fonts.warning,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
