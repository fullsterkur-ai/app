import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class TrainingHistoryScreen extends StatefulWidget {
  const TrainingHistoryScreen({super.key});

  @override
  State<TrainingHistoryScreen> createState() => _TrainingHistoryScreenState();
}

class _TrainingHistoryScreenState extends State<TrainingHistoryScreen> {
  // Demo history data. Replace with API data later.
  static final List<Map<String, dynamic>> _history = [
    {
      'name': 'Push Day',
      'date': DateTime(2026, 12, 2),
      'duration': '65 min',
      'exercises': 5,
      'sets': 18,
      'status': 'Completed',
    },
    {
      'name': 'Pull Day',
      'date': DateTime(2026, 11, 30),
      'duration': '58 min',
      'exercises': 5,
      'sets': 20,
      'status': 'Completed',
    },
    {
      'name': 'Leg Day',
      'date': DateTime(2026, 11, 28),
      'duration': '72 min',
      'exercises': 6,
      'sets': 22,
      'status': 'Completed',
    },
    {
      'name': 'Push Day',
      'date': DateTime(2026, 11, 26),
      'duration': '45 min',
      'exercises': 5,
      'sets': 12,
      'status': 'Incomplete',
    },
  ];

  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();

    // Start on the latest date containing workout history.
    _selectedDate = DateTime(2026, 12, 2);
    _focusedMonth = DateTime(2026, 12, 1);
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<Map<String, dynamic>> get _selectedSessions {
    return _history.where((session) {
      return _isSameDay(session['date'], _selectedDate);
    }).toList();
  }

  int get _completedCount =>
      _history.where((session) => session['status'] == 'Completed').length;

  void _changeMonth(int offset) {
    setState(() {
      _focusedMonth = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + offset,
        1,
      );

      _selectedDate = _dateOnly(_focusedMonth);
    });
  }

  void _selectDate(DateTime date) {
    setState(() {
      _selectedDate = date;
    });
  }

  void _changeSelectedMonth(DateTime date) {
    setState(() {
      _focusedMonth = DateTime(date.year, date.month, 1);
      _selectedDate = date;
    });
  }

  void _showMonthPicker() {
    int selectedMonth = _focusedMonth.month;
    int selectedYear = _focusedMonth.year;

    final monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        return StatefulBuilder(
          builder: (context, setPickerState) {
            return Stack(
              children: [
                // Background barrier
                Positioned.fill(
                  child: GestureDetector(
                    onTap: () => overlayEntry.remove(),
                    child: ColoredBox(color: const Color(0x99000000)),
                  ),
                ),

                // Month picker
                Center(
                  child: Container(
                    width: 320,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColor.secondary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Month',
                          style: TextStyle(
                            color: AppColor.fonts.primary,
                            fontSize: AppFont.header.secondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Year selector
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Year',
                              style: TextStyle(
                                color: AppColor.fonts.secondary,
                                fontSize: AppFont.normal,
                              ),
                            ),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    setPickerState(() {
                                      if (selectedYear > 2020) {
                                        selectedYear--;
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Icon(
                                      LucideIcons.chevron_left,
                                      color: AppColor.fonts.primary,
                                      size: 18,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$selectedYear',
                                  style: TextStyle(
                                    color: AppColor.fonts.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: AppFont.normal,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    setPickerState(() {
                                      if (selectedYear < 2035) {
                                        selectedYear++;
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Icon(
                                      LucideIcons.chevron_right,
                                      color: AppColor.fonts.primary,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        Text(
                          'Month',
                          style: TextStyle(
                            color: AppColor.fonts.secondary,
                            fontSize: AppFont.normal,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Month selection grid
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 2,
                              ),
                          itemCount: 12,
                          itemBuilder: (context, index) {
                            final month = index + 1;
                            final isSelected = selectedMonth == month;

                            return GestureDetector(
                              onTap: () {
                                setPickerState(() {
                                  selectedMonth = month;
                                });
                              },
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColor.primary
                                      : AppColor.background,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColor.primary
                                        : AppColor.fonts.secondary,
                                  ),
                                ),
                                child: Text(
                                  monthNames[index].substring(0, 3),
                                  style: TextStyle(
                                    color: isSelected
                                        ? AppColor.background
                                        : AppColor.fonts.primary,
                                    fontSize: AppFont.normal,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // Actions
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            GestureDetector(
                              onTap: () => overlayEntry.remove(),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Text(
                                  'Cancel',
                                  style: TextStyle(
                                    color: AppColor.fonts.secondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            GestureDetector(
                              onTap: () {
                                _changeSelectedMonth(
                                  DateTime(selectedYear, selectedMonth, 1),
                                );
                                overlayEntry.remove();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColor.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Apply',
                                  style: TextStyle(
                                    color: AppColor.background,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    Overlay.of(context).insert(overlayEntry);
  }

  @override
  Widget build(BuildContext context) {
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
            'Review your workout activity by selecting a date.',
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

  Widget _buildSummary() {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: 'Total sessions',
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
            label: 'Incomplete',
            value: '${_history.length - _completedCount}',
          ),
        ),
      ],
    );
  }

  Widget _buildCalendar() {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);

    final daysInMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + 1,
      0,
    ).day;

    // Monday is the first day of the calendar.
    final startingOffset = firstDay.weekday - 1;

    final monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.secondary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          // Month navigation
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _showMonthPicker,
                  child: Row(
                    children: [
                      Text(
                        '${monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                        style: TextStyle(
                          color: AppColor.fonts.primary,
                          fontSize: AppFont.header.tertiary,
                          fontWeight: FontWeight.bold,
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

          // Weekday headings
          Row(
            children: weekdays.map((day) {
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

          // Calendar dates
          ...List.generate(6, (week) {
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

                  final hasHistory = _history.any(
                    (session) => _isSameDay(session['date'], date),
                  );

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

                            // Workout indicator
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

          // Calendar legend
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
                'Workout recorded',
                style: TextStyle(color: AppColor.fonts.secondary, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedDay() {
    final sessions = _selectedSessions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: SecondaryHeading(text: 'Daily Activity')),
            Text(
              '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
              style: TextStyle(color: AppColor.fonts.secondary, fontSize: 12),
            ),
          ],
        ),

        const SizedBox(height: 14),

        if (sessions.isEmpty)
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
                  'No workouts recorded',
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: AppFont.normal,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Select another date to view your training history.',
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
          ...sessions.map((session) => _HistoryCard(session: session)),
      ],
    );
  }
}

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

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.session});

  final Map<String, dynamic> session;

  @override
  Widget build(BuildContext context) {
    final completed = session['status'] == 'Completed';

    return Container(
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
          Row(
            children: [
              Expanded(
                child: Text(
                  session['name'].toString(),
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontSize: AppFont.header.tertiary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                session['status'].toString(),
                style: TextStyle(
                  color: completed
                      ? AppColor.fonts.success
                      : AppColor.fonts.warning,
                  fontSize: AppFont.normal - 1,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              _SessionInfo(
                icon: LucideIcons.clock,
                value: session['duration'].toString(),
              ),
              const SizedBox(width: 12),
              _SessionInfo(
                icon: LucideIcons.dumbbell,
                value: '${session['exercises']} exercises',
              ),
              const SizedBox(width: 12),
              _SessionInfo(
                icon: LucideIcons.check,
                value: '${session['sets']} sets',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SessionInfo extends StatelessWidget {
  const _SessionInfo({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColor.fonts.secondary),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColor.fonts.secondary, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
