/// Edit profile screen for updating student/faculty details.
///
/// Allows editing of name, phone, course/batch, and profile picture.
/// Profile images are picked via [ImagePicker], uploaded to Supabase
/// Storage through [ApiService.uploadProfileImage], and synced to the
/// backend via [ApiService.updateProfile]. Read-only fields (email,
/// register number) are displayed but not editable.
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';

class EditProfileScreen extends StatefulWidget {
  final String currentName;
  final String currentPhone;
  final String currentCourse;
  final String currentBatch;
  final String currentImage; // URL or Path
  final String currentEmail;
  final String currentRegNo;

  const EditProfileScreen({
    super.key,
    required this.currentName,
    required this.currentPhone,
    required this.currentCourse,
    required this.currentBatch,
    required this.currentImage,
    required this.currentEmail,
    required this.currentRegNo,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _courseController;
  late TextEditingController _batchController;

  String? _pickedImagePath;
  XFile? _lastPickedFile; // NEW: To store the actual file for upload
  final ImagePicker _picker = ImagePicker();

  bool _isLoading = false;
  String userRole = "student";

  @override
  void initState() {
    super.initState();
    _loadUserRole();
    _nameController = TextEditingController(text: widget.currentName);
    _phoneController = TextEditingController(text: widget.currentPhone);
    _courseController = TextEditingController(text: widget.currentCourse);
    _batchController = TextEditingController(text: widget.currentBatch);
    _pickedImagePath = widget.currentImage;
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userRole = prefs.getString('user_role') ?? "student";
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _courseController.dispose();
    _batchController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _lastPickedFile = image;
          _pickedImagePath = image.path;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to pick image: $e")),
      );
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);

    // 1. Upload profile image to Supabase if a new one was picked
    String? finalUrl;
    if (_pickedImagePath != null && _pickedImagePath!.isNotEmpty && !_pickedImagePath!.startsWith('http')) {
      try {
        if (_lastPickedFile != null) {
          finalUrl = await ApiService.uploadProfileImage(_lastPickedFile);
        }
      } catch (e) {
        debugPrint("Upload failed: $e");
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to upload image: $e")),
          );
        }
        setState(() => _isLoading = false);
        return;
      }
    } else if (_pickedImagePath != null && _pickedImagePath!.startsWith('http')) {
      finalUrl = _pickedImagePath;
    }

    // 2. Push all changes to backend — api_service.dart will persist ALL fields
    //    to SharedPreferences from the backend response automatically.
    try {
      await ApiService.updateProfile(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        course: _courseController.text.trim(),
        batch: _batchController.text.trim(),
        profileImage: finalUrl,
      );
    } catch (e) {
      debugPrint("Failed to sync profile: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to save to database: $e")),
        );
      }
      setState(() => _isLoading = false);
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile updated successfully!")),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? backgroundImage;
    if (_pickedImagePath != null && _pickedImagePath!.isNotEmpty) {
       // Check if it's a network URL or a local file path
       if (_pickedImagePath!.startsWith('http') || _pickedImagePath!.startsWith('https')) {
         backgroundImage = NetworkImage(_pickedImagePath!);
       } else {
         if (kIsWeb) {
           backgroundImage = NetworkImage(_pickedImagePath!); // Blob URL on web
         } else {
           backgroundImage = FileImage(File(_pickedImagePath!));
         }
       }
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Edit Profile")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Picture Picker
                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      children: [
                         CircleAvatar(
                          radius: 56,
                          backgroundColor: AppColors.primarySoft,
                          backgroundImage: backgroundImage,
                          child: _pickedImagePath == null || _pickedImagePath!.isEmpty
                              ? Text(
                                  widget.currentName.isNotEmpty
                                      ? widget.currentName[0].toUpperCase()
                                      : 'S',
                                  style: AppTextStyles.display.copyWith(
                                      color: AppColors.primary, fontSize: 40),
                                )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.surface, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt_outlined,
                                color: AppColors.textOnPrimary, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: Text(
                    "Tap to change profile picture",
                    style: AppTextStyles.caption,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Form Fields
                AppTextField(
                    label: "Full Name",
                    controller: _nameController,
                    prefixIcon: Icons.person_outline),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                    label: "Phone Number",
                    controller: _phoneController,
                    prefixIcon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                    label: userRole == "faculty"
                        ? "Department / Org"
                        : "Course / Branch",
                    controller: _courseController,
                    prefixIcon: Icons.school_outlined),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                    label: userRole == "faculty"
                        ? "Designation"
                        : "Batch / Year",
                    controller: _batchController,
                    prefixIcon: Icons.calendar_today_outlined),
                const SizedBox(height: AppSpacing.md),

                // Read-only fields
                _buildReadOnlyField(
                    "Email Address", widget.currentEmail, Icons.email_outlined),
                const SizedBox(height: AppSpacing.md),
                _buildReadOnlyField(
                    "Register Number", widget.currentRegNo, Icons.badge_outlined),

                const SizedBox(height: AppSpacing.xl),

                // Save Button
                AppButton(
                  label: 'Save Changes',
                  icon: Icons.check,
                  isLoading: _isLoading,
                  onPressed: _isLoading ? null : _saveProfile,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.sm + 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.textMuted, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(value,
                    style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
