import 'package:flutter/widgets.dart';
import 'package:app/core/constants/theme/colors.dart';
import 'package:flutter/material.dart';
import 'package:app/presentation/screens/app/create_program.dart';
import 'package:app/presentation/screens/app/new_empty_workout.dart';
import 'package:app/presentation/screens/app/workout_session.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:app/presentation/screens/app/explore_programs.dart';

class TrainingScreen extends StatelessWidget {
  /*@override
  Widget build(BuildContext context) {
    return Text('train');
  }*/

  @override
  Widget build(BuildContext context) => Localizations(
    locale: const Locale('en', 'US'),
    delegates: const [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    child: Scaffold(
      backgroundColor: AppColor.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 55, 20, 30),
          children: [
            // Today's training heading
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Today's Training",
                  style: TextStyle(
                    color: AppColor.fonts.secondary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Week 4 • Day 2',
                  style: TextStyle(color: AppColor.fonts.primary, fontSize: 13),
                ),
              ],
            ),

            const SizedBox(height: 26),

            Text(
              'PPL training',
              style: TextStyle(
                color: AppColor.fonts.primary,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 12),

            // Exercise list
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Column(
                children: [
                  _exerciseRow('Deadlifts', '200kg', true),
                  _exerciseRow('Deadlifts (paused)', '130kg', false),
                  _exerciseRow('Bent-over Row', '100kg', true),
                  _exerciseRow('Back Extensions', '40kg', false),
                  _exerciseRow('Bicep Curls (Dumbbell)', '25kg', true),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Start training
            _actionButton(
              context,
              'Start training',
              primary: true,
              action: 'start',
            ),

            const SizedBox(height: 24),

            Text(
              'Quick actions',
              style: TextStyle(
                color: AppColor.fonts.secondary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            _actionButton(context, 'New empty workout', action: 'empty'),

            const SizedBox(height: 12),

            _actionButton(context, 'Create program', action: 'create'),

            const SizedBox(height: 12),

            _actionButton(context, 'Explore programs', action: 'explore'),
          ],
        ),
      ),
    ),
  );

  Widget _exerciseRow(String name, String weight, bool shaded) {
    return Container(
      color: shaded ? const Color(0xFF363636) : AppColor.background,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: TextStyle(color: AppColor.fonts.primary, fontSize: 14),
            ),
          ),
          Text(
            weight,
            style: TextStyle(color: AppColor.fonts.primary, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    BuildContext context,
    String label, {
    bool primary = false,
    required String action,
  }) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: () {
          if (action == 'start') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WorkoutSessionScreen()),
            );
          } else if (action == 'create') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateProgramScreen()),
            );
          } else if (action == 'empty') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NewEmptyWorkoutScreen()),
            );
          } else if (action == 'explore') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExploreProgramsScreen()),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('$label page will be implemented next.')),
            );
          }
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: primary ? AppColor.primary : Colors.transparent,
          foregroundColor: AppColor.fonts.primary,
          side: BorderSide(
            color: primary ? AppColor.primary : const Color(0xFF454545),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
