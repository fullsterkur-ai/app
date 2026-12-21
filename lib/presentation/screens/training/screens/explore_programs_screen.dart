import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/buttons.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:app/presentation/widgets/inputs/base.dart';
import 'package:app/presentation/widgets/inputs/text_input.dart';
import 'package:app/utils/notifications.dart';
import 'package:app/services/periodization.service.dart';
import 'package:flutter/widgets.dart';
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

  final PeriodizationService _periodizationService = PeriodizationService();

  List<Map<String, dynamic>> _programs = [];

  bool _isLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();

    _searchController.addListener(_onSearchChanged);
    _loadPrograms();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPrograms() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final programs = await _periodizationService.getPrograms();

      if (!mounted) return;

      setState(() {
        _programs = programs;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _loadError = error.toString();
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged() {
    setState(() {});
  }

  Future<void> _addProgram() async {
    final created = await context.push<bool>('/app/train/add-program');

    if (!mounted) return;

    if (created == true) {
      await _loadPrograms();

      if (!mounted) return;

      showNotification(context, title: 'Program created successfully.');
    }
  }

  Future<void> _openProgramDetails(Map<String, dynamic> program) async {
    try {
      final details = await _periodizationService.getProgram(
        program['_id'].toString(),
      );

      if (!mounted) return;

      _showProgramDetails(details);
    } catch (error) {
      if (!mounted) return;

      showNotification(
        context,
        title: 'Unable to load program details: $error',
      );
    }
  }

  List<Map<String, dynamic>> get _filteredPrograms {
    final query = _searchController.text.toLowerCase().trim();

    return _programs.where((program) {
      final matchesGoal =
          _selectedGoal == 'All' || program['goal'] == _selectedGoal;

      final matchesSearch =
          program['name'].toString().toLowerCase().contains(query) ||
          program['description'].toString().toLowerCase().contains(query);

      return matchesGoal && matchesSearch;
    }).toList();
  }

  void _showProgramDetails(Map<String, dynamic> program) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Program details',
      barrierColor: const Color(0x99000000),
      pageBuilder: (dialogContext, _, _) {
        return Center(
          child: AppContainer(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SecondaryHeading(text: program['name']),
                  const SizedBox(height: 16),

                  _DetailRow(label: 'Goal', value: program['goal']),
                  _DetailRow(label: 'Level', value: program['level']),
                  _DetailRow(
                    label: 'Duration',
                    value: '${program['durationWeeks']} weeks',
                  ),
                  _DetailRow(
                    label: 'Training days',
                    value: '${program['daysPerWeek']} days/week',
                  ),
                  _DetailRow(label: 'Equipment', value: program['equipment']),

                  const SizedBox(height: 12),

                  Text(
                    program['description'],
                    style: TextStyle(
                      color: AppColor.fonts.secondary,
                      fontSize: AppFont.normal,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Button(
                    text: 'Use program',
                    onTap: () {
                      Navigator.pop(dialogContext);

                      showNotification(
                        context,
                        title: 'Program selection will be connected later.',
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  Button(
                    text: 'Close',
                    variant: ButtonVariant.secondary,
                    onTap: () => Navigator.pop(dialogContext),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGoalFilters() {
    const goals = ['All', 'Strength', 'Bodybuilding', 'Competition'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: goals.map((goal) {
          final selected = _selectedGoal == goal;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Button(
              text: goal,
              width: goal == 'All'
                  ? 60
                  : goal == 'Strength'
                  ? 100
                  : 130,
              variant: selected
                  ? ButtonVariant.primary
                  : ButtonVariant.secondary,
              onTap: () {
                setState(() {
                  _selectedGoal = goal;
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildProgramCard(Map<String, dynamic> program) {
    return GestureDetector(
      onTap: () => _openProgramDetails(program),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppContainer(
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
                          fontSize: AppFont.header.tertiary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevron_right,
                      color: AppColor.fonts.secondary,
                      size: 20,
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  program['description'],
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: AppFont.normal,
                  ),
                ),

                const SizedBox(height: 14),

                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _ProgramTag(text: program['goal']),
                    _ProgramTag(text: program['level']),
                    _ProgramTag(text: '${program['durationWeeks']} weeks'),
                    _ProgramTag(text: '${program['daysPerWeek']} days/week'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgramList(List<Map<String, dynamic>> programs) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            'Loading programs...',
            style: TextStyle(color: AppColor.fonts.secondary),
          ),
        ),
      );
    }

    if (_loadError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          children: [
            Text(
              'Unable to load programs.',
              style: TextStyle(color: AppColor.fonts.secondary),
            ),
            const SizedBox(height: 12),
            Button(text: 'Try Again', onTap: _loadPrograms),
          ],
        ),
      );
    }

    if (programs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            'No programs found.',
            style: TextStyle(color: AppColor.fonts.secondary),
          ),
        ),
      );
    }

    return Column(children: programs.map(_buildProgramCard).toList());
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

          SecondaryHeading(text: 'Find your training program'),

          const SizedBox(height: 6),

          Text(
            'Browse programs based on your training goals.',
            style: TextStyle(
              color: AppColor.fonts.secondary,
              fontSize: AppFont.normal,
            ),
          ),

          const SizedBox(height: 20),

          Button(text: 'Add Program', onTap: _addProgram),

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

          _buildProgramList(programs),
        ],
      ),
    );
  }
}

class _ProgramTag extends StatelessWidget {
  const _ProgramTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: AppColor.fonts.secondary,
        fontSize: AppFont.normal,
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: AppColor.fonts.secondary,
                fontSize: AppFont.normal,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: AppColor.fonts.primary,
              fontSize: AppFont.normal,
            ),
          ),
        ],
      ),
    );
  }
}
