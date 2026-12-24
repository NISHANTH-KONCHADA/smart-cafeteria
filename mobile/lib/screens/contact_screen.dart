/// Contact/support screen for submitting queries.
///
/// Provides a form with a message field. Auto-fills name and email from
/// the logged-in student's session. Submits to `POST /auth/contact`.
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';

/// Screen allowing students to submit support queries to the cafeteria team.
class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  bool _isSubmitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitQuery() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      await ApiService.submitContactQuery(_messageController.text.trim());
      if (mounted) {
        setState(() {
          _submitted = true;
          _isSubmitting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to submit: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Get in Touch")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: _submitted ? _buildSuccessView() : _buildFormView(),
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: AppSpacing.xxl),
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: AppColors.successSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_circle,
                color: AppColors.success, size: 44),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            "Query Submitted!",
            style: AppTextStyles.title,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            "We'll get back to you soon.\nThank you for reaching out!",
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Go Back',
            expand: false,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildFormView() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header card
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
                  child: const Icon(Icons.support_agent_outlined,
                      color: AppColors.primary, size: 28),
                ),
                const SizedBox(height: AppSpacing.md),
                Text("How can we help?", style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  "Have a question or feedback? Drop us a message and we'll respond as soon as possible.",
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Message field
          AppTextField(
            label: 'Your Message',
            hint: "Describe your issue, feedback, or question...",
            controller: _messageController,
            maxLines: 6,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return "Please enter your message";
              }
              if (value.trim().length < 10) {
                return "Message should be at least 10 characters";
              }
              return null;
            },
          ),

          const SizedBox(height: AppSpacing.lg),

          AppButton(
            label: 'Submit Query',
            icon: Icons.send_outlined,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting ? null : _submitQuery,
          ),
        ],
      ),
    );
  }
}
