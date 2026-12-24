/// Terms and Conditions / Privacy Policy screen.
///
/// Displays the app's terms of service and privacy policy
/// in a scrollable view with the app's maroon theme.
import 'package:flutter/material.dart';

/// Static screen displaying Terms & Conditions and Privacy Policy.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5F5),
      appBar: AppBar(
        title: const Text("Terms & Privacy", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF800000),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF800000), Color(0xFF4A0000)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  const Icon(Icons.shield_outlined, color: Colors.white, size: 40),
                  const SizedBox(height: 8),
                  const Text(
                    "Smart Cafeteria",
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Terms of Service & Privacy Policy",
                    style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Last updated: February 2026",
                    style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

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

            const SizedBox(height: 32),

            // Footer
            Center(
              child: Text(
                "© 2026 Smart Cafeteria — Amrita Vishwa Vidyapeetham",
                style: TextStyle(color: Colors.grey[500], fontSize: 11),
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF800000).withOpacity(0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF800000),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              content,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF4B5563),
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
