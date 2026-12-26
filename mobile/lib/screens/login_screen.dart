/// Student/Faculty login screen for the Smart Cafeteria mobile application.
///
/// Accepts a student roll number, email, or faculty ID and a password.
/// Automatically derives the institutional email from the raw input and
/// stores the JWT token, user role, and name in [SharedPreferences] on
/// successful authentication.
///
/// See also:
/// - [RegisterScreen] for new account creation.
/// - [ResetPasswordScreen] for password recovery.
/// - [ApiService.login] for the backend request.
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'home_screen.dart';
import 'register_screen.dart';
import 'reset_password_screen.dart';
import '../services/api_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();
  bool isLoading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _enterDemoMode() async {
    setState(() => isLoading = true);
    await ApiService.enterDemoMode();
    if (!mounted) return;
    setState(() => isLoading = false);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  void _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter both Student ID and Password")),
      );
      return;
    }

    setState(() => isLoading = true);

    // Parse Input
    String input = _emailController.text.trim();
    String email;
    String regNo;

    if (input.contains('@')) {
      email = input.toLowerCase();
      regNo = email.split('@')[0];
    } else {
      String rawInput = input.toLowerCase();
      // If it looks like a student roll number (starts with u4 or cb.sc)
      if (rawInput.startsWith('u4') || rawInput.startsWith('cb.sc.')) {
        regNo = rawInput;
        if (!regNo.startsWith('cb.sc.')) {
          email = "cb.sc.$regNo@cb.students.amrita.edu";
        } else {
          email = "$regNo@cb.students.amrita.edu";
        }
      } else {
        // Assume faculty for other string inputs
        regNo = rawInput;
        email = "$regNo@cb.amrita.edu";
      }
    }

    final result = await ApiService.login(
      email,
      _passwordController.text.trim(),
    );

    setState(() => isLoading = false);

    if (result['success']) {
      // Save User Details locally
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('register_no', regNo);
      await prefs.setString('email', email);
      await prefs.setString('user_role', result['role'] ?? 'student'); // NEW: Store role

      // Update name if returned
      if (result['student_name'] != null) {
        await prefs.setString('student_name', result['student_name']);
      }

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? "Login failed")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Brand header
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                          ),
                          child: const Icon(
                            Icons.restaurant_menu,
                            color: AppColors.primary,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text('Smart Cafeteria', style: AppTextStyles.display),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Welcome back! Please login to your account.',
                          style: AppTextStyles.body,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Form
                  AppTextField(
                    label: 'Student ID',
                    hint: 'Enter your ID',
                    controller: _emailController,
                    prefixIcon: Icons.badge_outlined,
                    keyboardType: TextInputType.emailAddress,
                    onSubmitted: (_) => _passwordFocus.requestFocus(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Password',
                    hint: '••••••••',
                    controller: _passwordController,
                    focusNode: _passwordFocus,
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
                    onSubmitted: (_) => _login(),
                  ),

                  // Forgot password
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ResetPasswordScreen()),
                        );
                      },
                      child: Text(
                        'Forgot password?',
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: AppColors.primary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Login',
                    icon: Icons.login,
                    isLoading: isLoading,
                    onPressed: _login,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Try Demo',
                    icon: Icons.explore_outlined,
                    variant: AppButtonVariant.outline,
                    onPressed: isLoading ? null : _enterDemoMode,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Center(
                    child: Text(
                      'Explore live menu & sample orders without signing in',
                      style: AppTextStyles.caption,
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Register link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Don't have an account? ", style: AppTextStyles.body),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RegisterScreen()),
                          );
                        },
                        child: Text(
                          'Register here',
                          style: AppTextStyles.bodyStrong.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
