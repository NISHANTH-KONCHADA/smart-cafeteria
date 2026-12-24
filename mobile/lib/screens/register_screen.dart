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

  @override
  Widget build(BuildContext context) {
    // Determine title based on step
    String title = "Registration";
    if (_currentStep == 0) title = "Step 1: Enter Email";
    if (_currentStep == 1) title = "Step 2: Verify OTP";
    if (_currentStep == 2) title = "Step 3: Set Details";

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF8B0037),
        elevation: 0,
        leading: const BackButton(color: Colors.white),
        title: Text(title, style: const TextStyle(color: Colors.white)),
      ),
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8B0037), Colors.white],
            stops: [0.0, 0.3],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 8,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_currentStep == 0) ...[
                      const Text(
                        "College Email",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          hintText: "Enter @cb.students.amrita.edu or @cb.amrita.edu",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.email),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _sendOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B0037),
                            foregroundColor: Colors.white,
                          ),
                          child: isLoading 
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text("Send OTP"),
                        ),
                      ),
                    ] else if (_currentStep == 1) ...[
                      Text(
                        "Enter OTP sent to ${_emailController.text}",
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _otpController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        style: const TextStyle(letterSpacing: 5),
                        decoration: const InputDecoration(
                          hintText: "XXXXXX",
                          border: OutlineInputBorder(),
                        ),
                      ),
                       const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _verifyOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B0037),
                            foregroundColor: Colors.white,
                          ),
                          child: isLoading 
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text("Verify OTP"),
                        ),
                      ),
                    ] else if (_currentStep == 2) ...[
                      const TextField(
                        controller: null, // Just for display if needed, but we used email
                        enabled: false,
                        decoration: InputDecoration(
                          labelText: "Email Verified",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.check, color: Colors.green),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                           labelText: "Full Name",
                           border: OutlineInputBorder(),
                           prefixIcon: Icon(Icons.person),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: "Password",
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.lock),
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
                          labelText: "Confirm Password",
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.lock_outline),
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
                          onPressed: isLoading ? null : _completeRegistration,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B0037),
                            foregroundColor: Colors.white,
                          ),
                          child: isLoading 
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text("Finish Registration"),
                        ),
                      ),
                    ]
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
