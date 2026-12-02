import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class ExploreProgramsScreen extends StatefulWidget {
  const ExploreProgramsScreen({super.key});

  @override
  State<ExploreProgramsScreen> createState() => _ExploreProgramsScreenState();
}

class _ExploreProgramsScreenState extends State<ExploreProgramsScreen> {
  String _selectedGoal = 'All';
  String _searchQuery = '';

  final List<Map<String, dynamic>> _programs = [
    {
      'name': 'Beginner Strength',
      'goal': 'Strength',
      'level': 'Beginner',
      'duration': 8,
      'days': 3,
      'description': 'A beginner-friendly program focused on learning fundamental lifts and building strength.',
      'equipment': 'Full Gym',
    },
    {
      'name': 'Powerlifting Foundation',
      'goal': 'Strength',
      'level': 'Intermediate',
      'duration': 12,
      'days': 4,
      'description': 'A structured program focusing on squat, bench press and deadlift progression.',
      'equipment': 'Full Gym',
    },
    {
      'name': 'Muscle Building',
      'goal': 'Bodybuilding',
      'level': 'Intermediate',
      'duration': 8,
      'days': 5,
      'description': 'A hypertrophy-focused program covering major muscle groups with regular training sessions.',
      'equipment': 'Full Gym',
    },
    {
      'name': 'Home Workout',
      'goal': 'Bodybuilding',
      'level': 'Beginner',
      'duration': 6,
      'days': 3,
      'description': 'A simple home training program using bodyweight exercises and limited equipment.',
      'equipment': 'Bodyweight',
    },
    {
      'name': 'Competition Preparation',
      'goal': 'Competition',
      'level': 'Advanced',
      'duration': 12,
      'days': 5,
      'description':
          'A competition-oriented training template for experienced lifters.',
      'equipment': 'Full Gym',
    },
  ];

  List<Map<String, dynamic>> get _filteredPrograms {
    return _programs.where((program) {
      final matchesGoal =
          _selectedGoal == 'All' || program['goal'] == _selectedGoal;

      final matchesSearch = program['name'].toString().toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );

      return matchesGoal && matchesSearch;
    }).toList();
  }

  void _showProgramDetails(Map<String, dynamic> program) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColor.fonts.secondary.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  program['name'],
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _detailRow('Goal', program['goal']),
                _detailRow('Experience', program['level']),
                _detailRow('Duration', '${program['duration']} weeks'),
                _detailRow('Training days', '${program['days']} days/week'),
                _detailRow('Equipment', program['equipment']),
                const SizedBox(height: 16),
                Text(
                  program['description'],
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Program selection will be connected later.',
                          ),
                        ),
                      );
                    },
                    child: const Text('Use this program'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: AppColor.fonts.secondary),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _programCard(Map<String, dynamic> program) {
    return Card(
      color: AppColor.background,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColor.fonts.secondary.withOpacity(0.25)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showProgramDetails(program),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      program['name'],
                      style: TextStyle(
                        color: AppColor.fonts.primary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: AppColor.fonts.secondary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _infoChip(program['goal']),
                  _infoChip(program['level']),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.calendar_month,
                    size: 17,
                    color: AppColor.fonts.secondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${program['duration']} weeks',
                    style: TextStyle(color: AppColor.fonts.secondary),
                  ),
                  const SizedBox(width: 18),
                  Icon(
                    Icons.fitness_center,
                    size: 17,
                    color: AppColor.fonts.secondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${program['days']} days/week',
                    style: TextStyle(color: AppColor.fonts.secondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColor.fonts.secondary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(color: AppColor.fonts.primary, fontSize: 12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final programs = _filteredPrograms;

    return Localizations(
      locale: const Locale('en'),
      delegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      child: Scaffold(
        backgroundColor: AppColor.background,
        appBar: AppBar(
          backgroundColor: AppColor.background,
          foregroundColor: AppColor.fonts.primary,
          title: const Text('Explore Programs'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Find your training program',
              style: TextStyle(
                color: AppColor.fonts.primary,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Browse programs based on your training goals.',
              style: TextStyle(color: AppColor.fonts.secondary),
            ),
            const SizedBox(height: 20),

            TextField(
              style: TextStyle(color: AppColor.fonts.primary),
              decoration: InputDecoration(
                hintText: 'Search programs',
                hintStyle: TextStyle(color: AppColor.fonts.secondary),
                prefixIcon: Icon(Icons.search, color: AppColor.fonts.secondary),
                filled: true,
                fillColor: AppColor.fonts.secondary.withOpacity(0.08),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),

            const SizedBox(height: 16),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Strength', 'Bodybuilding', 'Competition']
                    .map(
                      (goal) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(goal),
                          selected: _selectedGoal == goal,
                          onSelected: (_) {
                            setState(() => _selectedGoal = goal);
                          },
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Available programs',
                  style: TextStyle(
                    color: AppColor.fonts.primary,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${programs.length} programs',
                  style: TextStyle(color: AppColor.fonts.secondary),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (programs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'No programs found.',
                    style: TextStyle(color: AppColor.fonts.secondary),
                  ),
                ),
              )
            else
              ...programs.map(_programCard),
          ],
        ),
      ),
    );
  }
}
