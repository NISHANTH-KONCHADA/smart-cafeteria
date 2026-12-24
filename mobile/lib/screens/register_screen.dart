/// Multi-step registration screen for new student/faculty accounts.
///
/// Guides the user through three sequential steps:
///  1. **Email entry** — validates the Amrita institutional email format.
///  2. **OTP verification** — confirms ownership of the email address.
///  3. **Account details** — sets name, password, and confirms password.
///
/// Uses [ApiService.sendOtp], [ApiService.verifyOtp], and
/// [ApiService.completeRegister] for each step respectively.
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  final String? initialEmail;
  final int initialStep;

  const RegisterScreen({
    super.key,
    this.initialEmail,
    this.initialStep = 0
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Step 1: Email
  late TextEditingController _emailController;

  // Step 2: OTP
  final TextEditingController _otpController = TextEditingController();

  // Step 3: Details
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  late int _currentStep;
  bool isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? "");
    _currentStep = widget.initialStep;
  }

  void _sendOtp() async {
    if (_emailController.text.isEmpty) {
      _showSnack("Please enter email");
      return;
    }
    // Updated Regex to allow both students and faculty domains
    final regex = RegExp(r"^[\w\.-]+@(cb\.students\.amrita\.edu|cb\.amrita\.edu)$");
    if (!regex.hasMatch(_emailController.text.trim())) {
      _showSnack("Invalid email format. Use college email (@cb.students.amrita.edu or @cb.amrita.edu)");
      return;
    }

    setState(() => isLoading = true);
    final result = await ApiService.sendOtp(_emailController.text.trim(), "REGISTER");
    setState(() => isLoading = false);

    if (result['success']) {
      setState(() => _currentStep = 1);
      _showSnack("OTP sent to your email");
    } else {
      _showSnack(result['message']);
    }
  }

  void _verifyOtp() async {
    if (_otpController.text.isEmpty) {
      _showSnack("Please enter OTP");
      return;
    }

    setState(() => isLoading = true);
    final result = await ApiService.verifyOtp(_emailController.text.trim(), _otpController.text.trim());
    setState(() => isLoading = false);

    if (result['success']) {
      setState(() => _currentStep = 2);
    } else {
      _showSnack(result['message']);
    }
  }

  void _completeRegistration() async {
    if (_nameController.text.isEmpty || _passwordController.text.isEmpty || _confirmPasswordController.text.isEmpty) {
      _showSnack("Please fill all fields");
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnack("Passwords do not match");
      return;
    }

    setState(() => isLoading = true);
    final result = await ApiService.completeRegister(
      _emailController.text.trim(),
      _otpController.text.trim(),
      _nameController.text.trim(),
      _passwordController.text.trim(),
      _confirmPasswordController.text.trim(),
    );
    setState(() => isLoading = false);

    if (result['success']) {
      if (mounted) {
        _showSnack("Registration Successful! Please Login.");
        Navigator.pop(context);
      }
    } else {
      _showSnack(result['message']);
    }
  }

  void _showSnack(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  String get _title {
    switch (_currentStep) {
      case 0:
        return 'Enter Email';
      case 1:
        return 'Verify OTP';
      default:
        return 'Set Details';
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
                    // Step indicator
                    Row(
                      children: List.generate(3, (i) {
                        final active = i <= _currentStep;
                        return Expanded(
                          child: Container(
                            height: 4,
                            margin: EdgeInsets.only(
                              right: i < 2 ? AppSpacing.sm : 0,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.primary
                                  : AppColors.border,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (_currentStep == 0) ...[
                      Text('College Email', style: AppTextStyles.heading),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'We will send a verification code to your institutional email.',
                        style: AppTextStyles.body,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppTextField(
                        label: 'Email',
                        hint: 'name@cb.students.amrita.edu or name@cb.amrita.edu',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: Icons.email_outlined,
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
                        'Enter the 6-digit code sent to ${_emailController.text}',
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
                        label: 'Verify OTP',
                        icon: Icons.verified_outlined,
                        isLoading: isLoading,
                        onPressed: _verifyOtp,
                      ),
                    ] else ...[
                      // Step 3: details
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                color: AppColors.success, size: 18),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                _emailController.text,
                                style: AppTextStyles.bodyStrong,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text('Verified',
                                style: AppTextStyles.caption.copyWith(
                                    color: AppColors.success)),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Full Name',
                        hint: 'Your name',
                        controller: _nameController,
                        prefixIcon: Icons.person_outline,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Password',
                        hint: 'Create a password',
                        controller: _passwordController,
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
                          onPressed: () => setState(() =>
                              _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Confirm Password',
                        hint: 'Repeat your password',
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
                        onSubmitted: (_) => _completeRegistration(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Finish Registration',
                        icon: Icons.check,
                        isLoading: isLoading,
                        onPressed: _completeRegistration,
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
