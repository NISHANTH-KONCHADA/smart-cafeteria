/// Password reset flow screen (OTP-based).
///
/// Three sequential steps:
///  1. **Enter email** — sends a RESET_PASSWORD OTP via [ApiService.sendOtp].
///  2. **Verify OTP** — confirms the code via [ApiService.verifyOtp].
///  3. **Set new password** — updates the password via [ApiService.resetPasswordComplete].
///
/// On success, pops back to the [LoginScreen] with a success message.
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  int _currentStep = 0;
  bool isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  void _sendOtp() async {
    if (_emailController.text.isEmpty) return;

    setState(() => isLoading = true);
    final result = await ApiService.sendOtp(_emailController.text.trim(), "RESET_PASSWORD");
    setState(() => isLoading = false);

    if (result['success']) {
      setState(() => _currentStep = 1);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("OTP Sent")));
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'])));
    }
  }

  void _verifyOtp() async {
    if (_otpController.text.isEmpty) return;

    setState(() => isLoading = true);
    final result = await ApiService.verifyOtp(_emailController.text.trim(), _otpController.text.trim());
    setState(() => isLoading = false);

    if (result['success']) {
      setState(() => _currentStep = 2);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'])));
    }
  }

  void _resetPassword() async {
    if (_newPasswordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Passwords do not match")));
      return;
    }

    setState(() => isLoading = true);
    final result = await ApiService.resetPasswordComplete(
      _emailController.text.trim(),
      _otpController.text.trim(),
      _newPasswordController.text.trim(),
      _confirmPasswordController.text.trim(),
    );
    setState(() => isLoading = false);

    if (result['success']) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password updated. Please Login.")));
        Navigator.pop(context);
      }
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'])));
    }
  }

  String get _title {
    switch (_currentStep) {
      case 0:
        return 'Reset Password';
      case 1:
        return 'Verify OTP';
      default:
        return 'New Password';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_currentStep == 0) ...[
                      Text('Forgot your password?', style: AppTextStyles.heading),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Enter your registered college email and we will send a reset code.',
                        style: AppTextStyles.body,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'Email',
                        hint: 'name@cb.amrita.edu',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_outlined,
                        onSubmitted: (_) => _sendOtp(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Send OTP',
                        icon: Icons.send_outlined,
                        isLoading: isLoading,
                        onPressed: _sendOtp,
                      ),
                    ] else if (_currentStep == 1) ...[
                      Text('Verify OTP', style: AppTextStyles.heading),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Enter the code sent to ${_emailController.text}',
                        style: AppTextStyles.body,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'OTP',
                        hint: 'XXXXXX',
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        prefixIcon: Icons.pin_outlined,
                        onSubmitted: (_) => _verifyOtp(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Verify',
                        icon: Icons.verified_outlined,
                        isLoading: isLoading,
                        onPressed: _verifyOtp,
                      ),
                    ] else ...[
                      Text('Set New Password', style: AppTextStyles.heading),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Choose a strong password for your account.',
                        style: AppTextStyles.body,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'New Password',
                        hint: '••••••••',
                        controller: _newPasswordController,
                        obscureText: _obscurePassword,
                        prefixIcon: Icons.lock_outline,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Confirm New Password',
                        hint: '••••••••',
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirmPassword,
                        prefixIcon: Icons.lock_outline,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () => setState(() =>
                              _obscureConfirmPassword =
                                  !_obscureConfirmPassword),
                        ),
                        onSubmitted: (_) => _resetPassword(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Set New Password',
                        icon: Icons.check,
                        isLoading: isLoading,
                        onPressed: _resetPassword,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
