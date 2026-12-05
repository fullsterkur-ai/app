import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/screens/training/widgets/program_card.dart';
import 'package:app/presentation/screens/training/widgets/program_details_sheet.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/utils/notifications.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';

class ExploreProgramsScreen extends StatefulWidget {
  const ExploreProgramsScreen({super.key});

  @override
  State<ExploreProgramsScreen> createState() => _ExploreProgramsScreenState();
}

class _ExploreProgramsScreenState extends State<ExploreProgramsScreen> {
  String _selectedGoal = 'All';

  final TextEditingController _searchController = TextEditingController();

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

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  List<Map<String, dynamic>> get _filteredPrograms {
    final searchQuery = _searchController.text.toLowerCase();

    return _programs.where((program) {
      final matchesGoal =
          _selectedGoal == 'All' || program['goal'] == _selectedGoal;

      final matchesSearch = program['name'].toString().toLowerCase().contains(
        searchQuery,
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
      builder: (sheetContext) => ProgramDetailsSheet(
        program: program,
        onUseProgram: () {
          Navigator.pop(sheetContext);
          showNotification(
            context,
            title: 'Program selection will be connected later.',
          );
        },
      ),
    );
  }

  Widget _buildGoalFilters() {
    const goals = ['All', 'Strength', 'Bodybuilding', 'Competition'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: goals.map((goal) {
          final isSelected = _selectedGoal == goal;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SizedBox(
              width: goal == 'Bodybuilding' ? 130 : 110,
              child: Button(
                text: goal,
                width: goal == 'Bodybuilding' ? 130 : 110,
                variant: isSelected
                    ? ButtonVariant.primary
                    : ButtonVariant.secondary,
                onTap: () {
                  setState(() {
                    _selectedGoal = goal;
                  });
                },
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final programs = _filteredPrograms;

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
          SecondaryHeading(text: 'Find your training program'),
          SizedBox(height: 6),
          Text(
            'Browse programs based on your training goals.',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),
          const SizedBox(height: 20),

          TextInput(
            inputProperties: InputProperties(
              controller: _searchController,
              placeholder: 'Search programs',
            ),
          ),
          const SizedBox(height: 16),

          _buildGoalFilters(),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available programs',
                style: TextStyle(
                  color: AppColor.fonts.primary,
                  fontSize: AppFont.header.tertiary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${programs.length} programs',
                style: TextStyle(
                  color: AppColor.fonts.secondary,
                  fontSize: AppFont.normal,
                ),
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
            ...programs.map(
              (program) => ProgramCard(
                program: program,
                onTap: () => _showProgramDetails(program),
              ),
            ),
        ],
      ),
    );
  }
}
