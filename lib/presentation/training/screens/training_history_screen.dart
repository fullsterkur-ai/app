import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class TrainingHistoryScreen extends StatelessWidget {
  const TrainingHistoryScreen({super.key});

  static const List<Map<String, dynamic>> _history = [
    {
      'name': 'Push Day',
      'date': 'December 02, 2026',
      'duration': '65 min',
      'exercises': 5,
      'sets': 18,
      'status': 'Completed',
    },
    {
      'name': 'Pull Day',
      'date': 'November 30, 2026',
      'duration': '58 min',
      'exercises': 5,
      'sets': 20,
      'status': 'Completed',
    },
    {
      'name': 'Leg Day',
      'date': 'November 28, 2026',
      'duration': '72 min',
      'exercises': 6,
      'sets': 22,
      'status': 'Completed',
    },
    {
      'name': 'Push Day',
      'date': 'November 26, 2026',
      'duration': '45 min',
      'exercises': 5,
      'sets': 12,
      'status': 'Incomplete',
    },
  ];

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
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: EdgeInsets.all(8),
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
            'Review your previous training sessions.',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
          const SizedBox(height: 22),

          _buildSummary(),
          const SizedBox(height: 24),

          SecondaryHeading(text: 'Recent Sessions'),
          const SizedBox(height: 14),

          ..._history.map((session) => _HistoryCard(session: session)),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final completed = _history
        .where((session) => session['status'] == 'Completed')
        .length;

    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: 'Total sessions',
            value: '${_history.length}',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryCard(label: 'Completed', value: '$completed'),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SummaryCard(
            label: 'Incomplete',
            value: '${_history.length - completed}',
          ),
        ),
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
          const SizedBox(height: 8),
          Text(
            session['date'].toString(),
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _SessionInfo(
                icon: LucideIcons.clock,
                value: session['duration'].toString(),
              ),
              const SizedBox(width: 18),
              _SessionInfo(
                icon: LucideIcons.dumbbell,
                value: '${session['exercises']} exercises',
              ),
              const SizedBox(width: 18),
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
