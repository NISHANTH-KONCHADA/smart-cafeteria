/// Terms and Conditions / Privacy Policy screen.
///
/// Displays the app's terms of service and privacy policy
/// in a scrollable view with the app's light minimal theme.
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

/// Static screen displaying Terms & Conditions and Privacy Policy.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Terms & Privacy")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          color: AppColors.primarySoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.shield_outlined,
                            color: AppColors.primary, size: 28),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text("Smart Cafeteria",
                          style: AppTextStyles.title),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        "Terms of Service & Privacy Policy",
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Last updated: February 2026",
                        style: AppTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppSpacing.lg),

                _buildSection("1. Acceptance of Terms",
                    "By downloading, installing, or using the Smart Cafeteria mobile application, you agree to be bound by these Terms of Service. If you do not agree, please do not use the application."),

                _buildSection("2. Description of Service",
                    "Smart Cafeteria is a campus dining platform developed for Amrita Vishwa Vidyapeetham. The app allows students and faculty to browse menus, pre-order meals, select time slots, make payments, and receive real-time queue updates."),

                _buildSection("3. User Accounts",
                    "You must register with a valid Amrita university email address. You are responsible for maintaining the confidentiality of your account credentials. Sharing accounts is prohibited."),

                _buildSection("4. Orders & Payments",
                    "All orders are subject to availability. Prices displayed in the app are final. Payments are processed through third-party payment gateways (Razorpay). Refunds for cancelled orders will be processed within 5-7 business days."),

                _buildSection("5. Cancellation Policy",
                    "Orders may be cancelled before they are marked as 'ARRIVED'. Once an order is being prepared, cancellation is not possible. No-shows may affect future ordering privileges."),

                _buildSection("6. User Conduct",
                    "Users must not misuse the platform, including but not limited to: placing fraudulent orders, manipulating the queue system, or using the app for unauthorized purposes."),

                _buildSection("7. Privacy Policy",
                    "We collect and store your name, email, phone number, and order history to provide our services. Your personal data is stored securely and is never sold to third parties. We use anonymized data for analytics to improve cafeteria operations and reduce food waste."),

                _buildSection("8. Data Security",
                    "All communication between the app and our servers is encrypted. Passwords are hashed using industry-standard algorithms. Payment data is handled entirely by our PCI-DSS compliant payment partner."),

                _buildSection("9. Notifications",
                    "By enabling notifications, you agree to receive order status updates, promotional offers, and cafeteria announcements. You can disable notifications at any time from your device settings."),

                _buildSection("10. Disclaimer",
                    "The app is provided 'as is' without warranties of any kind. We do not guarantee uninterrupted service. Menu availability, prices, and slot timings are subject to change without notice."),

                _buildSection("11. Contact",
                    "For any queries, concerns, or feedback regarding these terms, please use the 'Get in Touch' feature in the app or email us at support@smartcafeteria.amrita.edu."),

                const SizedBox(height: AppSpacing.xl),

                Center(
                  child: Text(
                    "© 2026 Smart Cafeteria — Amrita Vishwa Vidyapeetham",
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.heading),
            const SizedBox(height: AppSpacing.sm),
            Text(
              content,
              style: AppTextStyles.body.copyWith(height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
