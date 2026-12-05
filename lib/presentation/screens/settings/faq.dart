import 'package:app/core/constants/theme/colors.dart';
import 'package:app/core/constants/theme/fonts.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/material.dart';

class FAQScreen extends StatelessWidget {
  const FAQScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 28,
        children: [
          _section('General', const [
            _FAQItem(
              question: 'What is this application?',
              answer:
                  'This is an AI-powered fitness application designed '
                  'to help users improve their physical performance through '
                  'personalized training, recovery insights, and performance '
                  'analysis.',
            ),
            _FAQItem(
              question: 'Who is this application designed for?',
              answer:
                  'The application is designed for everyone, from '
                  'beginners to experienced athletes. While strength '
                  'development is the primary focus, it also supports '
                  'bodybuilding, endurance, and general health.',
            ),
            _FAQItem(
              question: 'What makes this application different from other fitness apps?',
              answer:
                  'It takes a comprehensive approach to fitness by '
                  'considering training, recovery, technique, and long-term '
                  'progress rather than focusing on individual workouts alone.',
            ),
          ]),
          _section('AI and Training', const [
            _FAQItem(
              question: 'How does the AI personalize my training?',
              answer:
                  'The AI considers your goals, training experience, '
                  'available equipment, training history, and performance '
                  'to provide personalized training recommendations.',
            ),
            _FAQItem(
              question: 'Can the application generate workout programs?',
              answer:
                  'Yes. The application can generate personalized '
                  'workout programs based on your goals, experience, '
                  'and capabilities.',
            ),
            _FAQItem(
              question:
                  'What is periodization, and how does the application use it?',
              answer:
                  'Periodization is the systematic organization of '
                  'training into different phases to manage fatigue and '
                  'optimize long-term performance. The application uses '
                  'periodization to help structure your training.',
            ),
            _FAQItem(
              question: 'Does the application support goals other than strength training?',
              answer:
                  'Yes. Although strength development is the primary '
                  'focus, the application also supports bodybuilding, '
                  'endurance, and general fitness goals.',
            ),
            _FAQItem(
              question: 'Does the application adapt my training based on performance and recovery?',
              answer:
                  'Yes. Training recommendations take your performance '
                  'and recovery into account to help manage training demands '
                  'and support continued progress.',
            ),
          ]),
          _section('Recovery and Health', const [
            _FAQItem(
              question: 'Why does the application consider recovery when planning training?',
              answer:
                  'Recovery plays an important role in physical '
                  'performance and adaptation. Considering recovery helps '
                  'manage fatigue and determine appropriate training demands.',
            ),
            _FAQItem(
              question:
                  'How does sleep affect training performance and recovery?',
              answer:
                  'Sleep is essential for recovery, physical adaptation, '
                  'and overall performance. The application considers sleep '
                  'as an important factor in your overall fitness.',
            ),
            _FAQItem(
              question: 'Can the application help me improve my overall fitness and health?',
              answer:
                  'Yes. The application takes a broader approach to '
                  'fitness by considering training, recovery, and other '
                  'factors that contribute to long-term health and performance.',
            ),
          ]),
          _section('Form and Technique Analysis', const [
            _FAQItem(
              question: 'How does form and technique analysis work?',
              answer:
                  'You can upload videos of your lifts and receive '
                  'AI-generated feedback on your lifting technique, movement, '
                  'and potential areas for improvement.',
            ),
            _FAQItem(
              question: 'Can I upload videos of my lifts for analysis?',
              answer:
                  'Yes. The application supports video uploads for '
                  'AI-powered lifting technique analysis.',
            ),
            _FAQItem(
              question: 'How accurate is the technique analysis?',
              answer:
                  'The analysis provides estimates and AI-generated '
                  'insights. Accuracy may vary depending on video quality, '
                  'visibility, and the movement being analyzed. Results '
                  'should be treated as guidance rather than definitive assessments.',
            ),
          ]),
          _section('Progress and Safety', const [
            _FAQItem(
              question: 'Can I track my long-term training progress?',
              answer:
                  'Yes. The application is designed to help you monitor '
                  'performance and training development over time.',
            ),
            _FAQItem(
              question: 'Are AI-generated recommendations always accurate?',
              answer:
                  'No. AI-generated recommendations and analyses are '
                  'estimates and may not always be accurate. Some features '
                  'are research-oriented and experimental.',
            ),
            _FAQItem(
              question: 'Can this application replace a qualified coach or medical professional?',
              answer:
                  'No. The application is intended as a supplementary '
                  'fitness tool and should not replace qualified coaches, '
                  'healthcare professionals, or registered dietitians.',
            ),
          ]),
          _section('Nutrition, Hydration & Environment', const [
            _FAQItem(
              question: 'How are Before, During, and After workout nutrition plans calculated?',
              answer:
                  'Nutrition and fluid targets adapt to your workout timing, '
                  'duration, intensity, body weight, recent sleep, mood, and '
                  'what you have already eaten or drunk today. Whenever you '
                  'log a meal or drink, the remaining targets and next-session '
                  'plan update automatically.',
            ),
            _FAQItem(
              question:
                  'Can I log local Sri Lankan foods using cups or plates?',
              answer:
                  'Type a food name in the search box or choose a category to see matching foods. Search for local staples such as rice and curry, '
                  'kiribath, string hoppers, pol roti, hoppers, dhal curry, '
                  'or international foods from USDA and Open Food Facts, then '
                  'choose a portion by cup, plate, spoon, or grams—or log any '
                  'custom food by weight.',
            ),
            _FAQItem(
              question: 'How does my gym environment (Indoor AC vs non-AC) affect recommendations?',
              answer:
                  'Local weather is used internally to estimate heat and '
                  'humidity for non-AC and outdoor workouts without needing '
                  'daily manual input. If you train in an Indoor AC gym, you '
                  'can adjust your gym temperature whenever it changes.',
            ),
            _FAQItem(
              question: 'How is sleep duration measured?',
              answer:
                  'Sleep time is estimated from the bedtime and wake time '
                  'you log—it is not sensor-measured. Your sleep and morning '
                  'mood help personalize daily recovery and nutrition cues, '
                  'and you can edit or swipe to delete entries anytime in '
                  'Settings → History.',
            ),
            _FAQItem(
              question:
                  'Can I turn off or limit nutrition and hydration reminders?',
              answer:
                  'Yes. Reminders are designed to stay quiet and unobtrusive. '
                  'You can view them anytime from the header bell icon, snooze '
                  'with Later, mute them using Mute reminders in the notification center, '
                  'or disable Device reminders under Settings → Notifications & Reminders.',
            ),
          ]),
        ],
      ),
    );
  }

  static Widget _section(String title, List<_FAQItem> questions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        SecondaryHeading(text: title),
        AppContainer(
          child: Column(
            children: [
              for (int i = 0; i < questions.length; i++) ...[
                questions[i],
                if (i != questions.length - 1)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Divider(color: Color(0xFF4A4A4A)),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FAQItem extends StatefulWidget {
  const _FAQItem({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  State<_FAQItem> createState() => _FAQItemState();
}

class _FAQItemState extends State<_FAQItem> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _expanded = !_expanded),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    widget.question,
                    style: TextStyle(
                      fontSize: AppFont.header.tertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _expanded ? '−' : '+',
                  style: TextStyle(
                    fontSize: AppFont.header.secondary,
                    color: AppColor.fonts.secondary,
                  ),
                ),
              ],
            ),
            if (_expanded)
              Text(widget.answer, style: const TextStyle(height: 1.6)),
          ],
        ),
      ),
    );
  }
}
