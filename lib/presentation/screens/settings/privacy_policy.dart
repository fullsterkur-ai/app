import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:app/presentation/widgets/heading.dart';
import 'package:flutter/widgets.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsGeometry.symmetric(vertical: 40, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          AppContainer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Text(
                  'Last updated: December 1, 2026',
                  style: TextStyle(color: AppColor.fonts.secondary),
                ),
                const Text(
                  'Your privacy matters to us. This Privacy Policy explains '
                  'what information we collect, how we use it, how it is '
                  'stored, and how we protect it when you use our application.',
                ),
              ],
            ),
          ),
          _section(
            '1. Information We Collect',
            'We collect information necessary to provide and improve our '
                'services. This may include:\n\n'
                'Account Information\n'
                '• Email address\n'
                '• Username\n'
                '• Name\n'
                '• Date of birth\n'
                '• Gender\n'
                '• Height and weight\n\n'
                'Training and Performance Information\n'
                '• Workout history\n'
                '• Training programs and schedules\n'
                '• Exercise performance and personal records\n'
                '• Progress and performance metrics\n\n'
                'Health and Recovery Information\n'
                '• Sleep-related information\n'
                '• Recovery metrics\n'
                '• Fatigue and other relevant recovery information\n\n'
                'Video Information\n'
                '• Videos uploaded for lifting technique analysis\n'
                '• Information extracted from those videos during analysis.',
          ),
          _section(
            '2. How We Use Your Information',
            'We use collected information to operate and improve the '
                'application and provide its features. This includes:\n\n'
                '• Creating and managing your account.\n'
                '• Generating personalized training recommendations.\n'
                '• Organizing training programs and periodization.\n'
                '• Analyzing lifting technique and movement.\n'
                '• Monitoring training performance and progress.\n'
                '• Providing recovery and health-related insights.\n'
                '• Improving the accuracy and effectiveness of our AI systems.',
          ),
          _section(
            '3. AI Processing and Model Training',
            'Our application uses AI systems to analyze information and '
                'provide personalized insights and recommendations.\n\n'
                'Your training history, performance metrics, recovery '
                'information, and other relevant data may be used to improve '
                'our AI models and services.\n\n'
                'However, your personal data will only be used for model '
                'training if you explicitly provide your consent. You are '
                'not required to consent to model training to use the '
                'application.\n\n'
                'AI processing is performed using our own infrastructure.',
          ),
          _section(
            '4. Video Uploads and Storage',
            'When you upload a video for technique analysis, it is temporarily '
                'stored using Microsoft Azure Blob Storage so that it can '
                'be processed.\n\n'
                'Uploaded videos are intended to be deleted immediately after '
                'analysis is completed, or within a maximum target period '
                'of approximately 10 minutes.\n\n'
                'Videos are used for the requested analysis and are not '
                'retained as permanent user content.',
          ),
          _section(
            '5. Authentication',
            'You may access your account using supported authentication '
                'methods, including email-based authentication and third-party '
                'sign-in providers such as Google and GitHub.\n\n'
                'When using third-party authentication, certain account '
                'information may be received from the provider to facilitate '
                'authentication and account management.',
          ),
          _section(
            '6. Data Storage and Security',
            'We use appropriate technical and organizational security '
                'measures to protect your information against unauthorized '
                'access, alteration, disclosure, or destruction.\n\n'
                'These measures include encryption and access controls '
                'where applicable.\n\n'
                'Although we take reasonable steps to protect your '
                'information, no system can guarantee absolute security.',
          ),
          _section(
            '7. Data Sharing',
            'We do not sell or rent your personal information to third parties.\n\n'
                'Your information is processed within our own infrastructure '
                'and may be stored using infrastructure providers such as '
                'Microsoft Azure for the operation of our services.\n\n'
                'We do not share your personal information with third parties '
                'for their independent marketing purposes.',
          ),
          _section(
            '8. Data Retention',
            'We retain personal information for as long as necessary to '
                'provide our services and maintain your account.\n\n'
                'Uploaded lifting videos are temporarily stored for processing '
                'and are intended to be deleted immediately after analysis '
                'or within approximately 10 minutes.\n\n'
                'Other information, including account and training data, '
                'may be retained while your account remains active.',
          ),
          _section(
            '9. Your Choices and Consent',
            'You have control over whether your information may be used '
                'for AI model training. Such use requires your explicit '
                'consent.\n\n'
                'You may choose whether to participate in model training '
                'without affecting your ability to use the application.\n\n'
                'Other privacy controls may be introduced as the application '
                'develops.',
          ),
          _section(
            '10. Children and Minors',
            'The application does not currently impose a minimum age '
                'restriction. However, users should ensure that their use '
                'of AI-generated training and health-related recommendations '
                'is appropriate for their age and circumstances.',
          ),
          _section(
            '11. Changes to This Privacy Policy',
            'We may update this Privacy Policy as our application and '
                'services evolve. Changes will be published within the '
                'application along with an updated revision date.\n\n'
                'We encourage you to review this policy periodically to '
                'stay informed about how your information is handled.',
          ),
          _section(
            '12. Contact Us',
            'If you have questions or concerns regarding this Privacy '
                'Policy or the handling of your personal information, '
                'please contact us through our official support channels.',
          ),
          AppContainer(
            child: Text(
              'By using this application, you acknowledge that you have '
              'read and understood this Privacy Policy.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColor.fonts.secondary),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _section(String title, String content) {
    return AppContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          SecondaryHeading(text: title),
          Text(content, style: const TextStyle(height: 1.6)),
        ],
      ),
    );
  }
}
