/// Password reset flow screen (OTP-based).
///
/// Three sequential steps:
///  1. **Enter email** — sends a RESET_PASSWORD OTP via [ApiService.sendOtp].
///  2. **Verify OTP** — confirms the code via [ApiService.verifyOtp].
///  3. **Set new password** — updates the password via [ApiService.resetPasswordComplete].
///
/// On success, pops back to the [LoginScreen] with a success message.
import 'package:flutter/material.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xFF8B0037),
        title: const Text("Reset Password"),
      ),
      body: Container(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            children: [
              if (_currentStep == 0) ...[
                const Text("Enter your registered college email", style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 20),
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: "Email",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 20),
                 SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _sendOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B0037),
                      foregroundColor: Colors.white,
                    ),
                    child: isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Send OTP"),
                  ),
                ),
              ] else if (_currentStep == 1) ...[
                 const Text("Enter OTP received on email", style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 20),
                TextField(
                  controller: _otpController,
                   keyboardType: TextInputType.number,
                   style: const TextStyle(letterSpacing: 5),
                  decoration: const InputDecoration(
                    labelText: "OTP",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.pin),
                  ),
                ),
                const SizedBox(height: 20),
                 SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _verifyOtp,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B0037),
                      foregroundColor: Colors.white,
                    ),
                    child: isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Verify"),
                  ),
                ),
              ] else if (_currentStep == 2) ...[
                 TextField(
                  controller: _newPasswordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: "New Password",
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                       icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                       onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                 TextField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  decoration: InputDecoration(
                    labelText: "Confirm New Password",
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock),
                     suffixIcon: IconButton(
                       icon: Icon(_obscureConfirmPassword ? Icons.visibility_off : Icons.visibility),
                       onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _resetPassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B0037),
                      foregroundColor: Colors.white,
                    ),
                    child: isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("Set New Password"),
                  ),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
