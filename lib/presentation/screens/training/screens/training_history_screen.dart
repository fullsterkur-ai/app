import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/screens/training/widgets/month_year_picker.dart';
import 'package:app/services/periodization.service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:app/core/constants/calendar_constants.dart';

class TrainingHistoryScreen extends StatefulWidget {
  const TrainingHistoryScreen({super.key});

  @override
  State<TrainingHistoryScreen> createState() => _TrainingHistoryScreenState();
}

class _TrainingHistoryScreenState extends State<TrainingHistoryScreen> {
  final _periodizationService = PeriodizationService();

  List<Map<String, dynamic>> _history = [];

  bool _isLoading = true;
  String? _loadError;

  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();

    final today = DateTime.now();

    _selectedDate = _dateOnly(today);
    _focusedMonth = DateTime(today.year, today.month, 1);

    _loadHistory();
  }

  // --------------------------------------------------
  // API
  // --------------------------------------------------

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final records = await _periodizationService.getTrainingHistory();

      final history = <Map<String, dynamic>>[];

      for (final record in records) {
        final timestamp = DateTime.tryParse(
          record['timestamp']?.toString() ?? '',
        );

        // Skip records without a valid timestamp.
        if (timestamp == null) continue;

        final localTimestamp = timestamp.toLocal();

        history.add({
          ...record,
          'timestamp': localTimestamp,
          'date': _dateOnly(localTimestamp),
        });
      }

      // Most recent feedback first.
      history.sort(
        (a, b) =>
            (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime),
      );

      if (!mounted) return;

      setState(() {
        _history = history;

        if (history.isNotEmpty) {
          _selectedDate = history.first['date'] as DateTime;

          _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // Date helpers
  // --------------------------------------------------

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<Map<String, dynamic>> get _selectedRecords {
    return _history.where((record) {
      return _isSameDay(record['date'] as DateTime, _selectedDate);
    }).toList();
  }

  int get _completedCount {
    return _history.where((record) {
      return record['recommended_action'] == 'completed';
    }).length;
  }

  // --------------------------------------------------
  // Calendar navigation
  // --------------------------------------------------

  void _changeMonth(int offset) {
    setState(() {
      _focusedMonth = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + offset,
        1,
      );

      _selectedDate = _focusedMonth;
    });
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = _dateOnly(date);
    });
  }

  void _changeSelectedMonth(DateTime date) {
    setState(() {
      _focusedMonth = DateTime(date.year, date.month, 1);

      _selectedDate = _focusedMonth;
    });
  }

  Future<void> _showMonthPicker() async {
    final selected = await MonthYearPicker.show(
      context,
      initialDate: _focusedMonth,
    );

    if (!mounted || selected == null) return;

    _changeSelectedMonth(selected);
  }

  // --------------------------------------------------
  // Main screen
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return ColoredBox(
        color: AppColor.background,
        child: Center(
          child: Text(
            'Loading training history...',
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: AppFont.normal,
            ),
          ),
        ),
      );
    }

    if (_loadError != null) {
      return ColoredBox(
        color: AppColor.background,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Could not load training history.',
                style: TextStyle(
                  color: AppColor.fonts.primary,
                  fontSize: AppFont.normal,
                ),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _loadHistory,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    'Retry',
                    style: TextStyle(
                      color: AppColor.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ColoredBox(
      color: AppColor.background,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Align(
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
          ),

          const SizedBox(height: 16),

          SecondaryHeading(text: 'Training History'),

          const SizedBox(height: 6),

          Text(
            'Review your exercise feedback by selecting a date.',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),

          const SizedBox(height: 22),

          _buildSummary(),

          const SizedBox(height: 24),

          _buildCalendar(),

          const SizedBox(height: 24),

          _buildSelectedDay(),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // Summary
  // --------------------------------------------------

  Widget _buildSummary() {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: 'Total records',
            value: '${_history.length}',
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _SummaryCard(label: 'Completed', value: '$_completedCount'),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _SummaryCard(
            label: 'Other results',
            value: '${_history.length - _completedCount}',
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // Calendar
  // --------------------------------------------------

  Widget _buildCalendar() {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);

    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;

    // Monday is the first day of the week.
    final startingOffset = firstDay.weekday - 1;

    final numberOfWeeks = ((startingOffset + daysInMonth) / 7).ceil();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          // Month navigation.
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _showMonthPicker,
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${CalendarConstants.months[_focusedMonth.month - 1]} '
                          '${_focusedMonth.year}',
                          style: TextStyle(
                            color: AppColor.fonts.primary,
                            fontSize: AppFont.header.tertiary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        LucideIcons.chevron_down,
                        size: 16,
                        color: AppColor.fonts.secondary,
                      ),
                    ],
                  ),
                ),
              ),

              GestureDetector(
                onTap: () => _changeMonth(-1),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    LucideIcons.chevron_left,
                    color: AppColor.fonts.primary,
                    size: 20,
                  ),
                ),
              ),

              GestureDetector(
                onTap: () => _changeMonth(1),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    LucideIcons.chevron_right,
                    color: AppColor.fonts.primary,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Weekday headings.
          Row(
            children: CalendarConstants.weekdays.map((day) {
              return Expanded(
                child: Center(
                  child: Text(
                    day,
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          // Calendar dates.
          ...List.generate(numberOfWeeks, (week) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: List.generate(7, (weekday) {
                  final dayNumber = week * 7 + weekday - startingOffset + 1;

                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return const Expanded(child: SizedBox(height: 46));
                  }

                  final date = DateTime(
                    _focusedMonth.year,
                    _focusedMonth.month,
                    dayNumber,
                  );

                  final selected = _isSameDay(date, _selectedDate);

                  final hasHistory = _history.any((record) {
                    return _isSameDay(record['date'] as DateTime, date);
                  });

                  return Expanded(
                    child: GestureDetector(
                      onTap: () => _selectDate(date),
                      child: Container(
                        height: 46,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColor.background
                              : const Color(0x00000000),
                          borderRadius: BorderRadius.circular(9),
                          border: selected
                              ? Border.all(color: AppColor.primary)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$dayNumber',
                              style: TextStyle(
                                color: selected
                                    ? AppColor.primary
                                    : AppColor.fonts.primary,
                                fontSize: AppFont.normal,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),

                            const SizedBox(height: 4),

                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: hasHistory
                                    ? AppColor.primary
                                    : const Color(0x00000000),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),

          const SizedBox(height: 12),

          // Calendar legend.
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: AppColor.primary,
                  shape: BoxShape.circle,
                ),
              ),

              const SizedBox(width: 7),

              Text(
                'Training feedback recorded',
                style: TextStyle(color: AppColor.fonts.secondary, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // Selected date
  // --------------------------------------------------

  Widget _buildSelectedDay() {
    final records = _selectedRecords;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: SecondaryHeading(text: 'Daily Activity')),
            Text(
              '${_selectedDate.day}/'
              '${_selectedDate.month}/'
              '${_selectedDate.year}',
              style: TextStyle(color: AppColor.fonts.secondary, fontSize: 12),
            ),
          ],
        ),

        const SizedBox(height: 14),

        if (records.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColor.secondary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(
                  LucideIcons.calendar_days,
                  color: AppColor.fonts.secondary,
                  size: 28,
                ),

                const SizedBox(height: 12),

                Text(
                  'No training feedback recorded',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: AppFont.normal,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Select another date to view your '
                  'training history.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
        else
          ...records.map((record) => _HistoryCard(record: record)),
      ],
    );
  }
}

// --------------------------------------------------
// Summary card
// --------------------------------------------------

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: AppFont.header.secondary,
              fontWeight: FontWeight.bold,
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

// --------------------------------------------------
// Exercise feedback card
// --------------------------------------------------

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.record});

  final Map<String, dynamic> record;

  @override
  Widget build(BuildContext context) {
    final action = record['recommended_action']?.toString() ?? '';

    final completed = action == 'completed';

    final status = _formatAction(action);

    final reason = record['reason']?.toString() ?? '';

    final week = record['week_number']?.toString() ?? '-';

    final completedSets = record['completed_sets']?.toString() ?? '-';

    final plannedSets = record['planned_sets']?.toString() ?? '-';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.background,
        border: Border.all(color: AppColor.secondary),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            record['exercise_name']?.toString() ?? 'Exercise',
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: AppFont.header.tertiary,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Week $week · $completedSets/$plannedSets sets',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            status,
            style: TextStyle(
              color: completed
                  ? AppColor.fonts.success
                  : AppColor.fonts.warning,
              fontWeight: FontWeight.w600,
            ),
          ),

          if (reason.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              reason,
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

  String _formatAction(String action) {
    switch (action) {
      case 'completed':
        return 'Completed';
      case 'incomplete':
        return 'Incomplete';
      case 'target_not_met':
        return 'Target not met';
      case 'high_effort':
        return 'High effort';
      default:
        return action.isEmpty
            ? 'Feedback recorded'
            : action.replaceAll('_', ' ');
    }
  }
}
