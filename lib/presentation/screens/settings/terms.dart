import 'package:app/core/constants/theme/colors.dart';
import 'package:app/presentation/widgets/container.dart';
import 'package:flutter/widgets.dart';
import 'package:app/presentation/widgets/heading.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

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
                  'Last updated: November 30, 2026',
                  style: TextStyle(color: AppColor.fonts.secondary),
                ),
                const Text(
                  'Please read these Terms and Conditions carefully before '
                  'using our application. By accessing or using our services, '
                  'you agree to be bound by these terms.',
                ),
              ],
            ),
          ),
          _section(
            '1. Acceptance of Terms',
            'By creating an account, accessing, or using this application, '
                'you acknowledge that you have read, understood, and agreed '
                'to these Terms and Conditions. If you do not agree with '
                'these terms, you must discontinue using the application.',
          ),
          _section(
            '2. Eligibility',
            'You must be legally capable of entering into a binding agreement '
                'to use our services. By using the application, you confirm '
                'that the information you provide is accurate and complete.',
          ),
          _section(
            '3. User Accounts',
            'You are responsible for maintaining the confidentiality of '
                'your account credentials and for all activities performed '
                'through your account. You agree to:\n\n'
                '• Provide accurate registration information.\n'
                '• Keep your login credentials secure.\n'
                '• Notify us of any unauthorized account access.\n'
                '• Not share or misuse your account.\n\n'
                'We reserve the right to suspend or terminate accounts that '
                'violate these terms.',
          ),
          _section(
            '4. Acceptable Use',
            'You agree not to:\n\n'
                '• Use the application for unlawful purposes.\n'
                '• Attempt to gain unauthorized access to our systems.\n'
                '• Interfere with the functionality or security of the service.\n'
                '• Upload malicious software or harmful content.\n'
                '• Exploit bugs or vulnerabilities for unauthorized purposes.\n'
                '• Misrepresent your identity or impersonate another person.',
          ),
          _section(
            '5. User Content',
            'You retain ownership of the content you submit or upload through '
                'the application. By submitting content, you grant us the '
                'permissions necessary to store, process, and display that '
                'content for the purpose of providing our services.\n\n'
                'You are responsible for ensuring that your submitted content '
                'does not violate applicable laws or third-party rights.',
          ),
          _section(
            '6. Intellectual Property',
            'All application content, branding, designs, software, graphics, '
                'and other materials, excluding user-submitted content, are '
                'owned by or licensed to us.\n\n'
                'You may not reproduce, distribute, modify, or commercially '
                'exploit these materials without prior authorization.',
          ),
          _section(
            '7. Privacy',
            'Your use of the application is also subject to our Privacy '
                'Policy. We may collect and process information necessary '
                'to operate, maintain, and improve our services.\n\n'
                'Please review our Privacy Policy to understand how your '
                'information is collected, used, and protected.',
          ),
          _section(
            '8. Third-Party Services',
            'Our application may integrate with or provide links to '
                'third-party services. We are not responsible for the '
                'availability, content, policies, or practices of these '
                'external services.',
          ),
          _section(
            '9. Service Availability',
            'We strive to maintain reliable access to our services but do '
                'not guarantee uninterrupted availability. We reserve the '
                'right to modify, suspend, or discontinue any part of the '
                'application without prior notice.',
          ),
          _section(
            '10. Limitation of Liability',
            'To the maximum extent permitted by applicable law, we shall not '
                'be liable for indirect, incidental, special, or consequential '
                'damages arising from your use of or inability to use the '
                'application.\n\n'
                'Nothing in these terms excludes liability that cannot '
                'legally be excluded under applicable law.',
          ),
          _section(
            '11. Termination',
            'We reserve the right to suspend or terminate your access to the '
                'application if you violate these terms or misuse our services.\n\n'
                'You may stop using the application at any time. Termination '
                'does not affect provisions that are intended to survive '
                'termination.',
          ),
          _section(
            '12. Changes to These Terms',
            'We may update these Terms and Conditions from time to time. '
                'Updated terms will be published within the application, '
                'along with a revised effective date.\n\n'
                'Continued use of the application after changes take effect '
                'constitutes acceptance of the updated terms, to the extent '
                'permitted by applicable law.',
          ),
          _section(
            '13. Governing Law',
            'These Terms and Conditions shall be governed by and interpreted '
                'in accordance with the applicable laws of Sri Lanka, '
                'without regard to conflict of law principles.',
          ),
          _section(
            '14. Contact Us',
            'If you have any questions, concerns, or requests regarding '
                'these Terms and Conditions, please contact us through '
                'our official support channels.',
          ),
          AppContainer(
            child: Text(
              'By continuing to use this application, you acknowledge that '
              'you have read and agree to these Terms and Conditions.',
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
