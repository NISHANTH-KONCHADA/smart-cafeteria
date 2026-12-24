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
        print("Upload failed: $e");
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
      print("Failed to sync profile: $e");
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
    ImageProvider backgroundImage;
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
    } else {
      backgroundImage = const NetworkImage("https://via.placeholder.com/150");
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF1F2937)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Edit Profile",
          style: TextStyle(color: Color(0xFF1F2937), fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Profile Picture Picker
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                     Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade200),
                        image: DecorationImage(
                          image: backgroundImage,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF800000),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Tap to change profile picture",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 24),

            // Form Fields
            _buildTextField("Full Name", _nameController, Icons.person_outline),
            const SizedBox(height: 20),
            _buildTextField("Phone Number", _phoneController, Icons.phone_outlined, keyboardType: TextInputType.phone),
            const SizedBox(height: 20),
            _buildTextField(userRole == "faculty" ? "Department / Org" : "Course / Branch", _courseController, Icons.school_outlined),
            const SizedBox(height: 20),
            _buildTextField(userRole == "faculty" ? "Designation" : "Batch / Year", _batchController, Icons.calendar_today_outlined),
            const SizedBox(height: 20),
            
            // Read-only fields (Dynamic)
            _buildReadOnlyField("Email Address", widget.currentEmail, Icons.email_outlined),
            const SizedBox(height: 20),
            _buildReadOnlyField("Register Number", widget.currentRegNo, Icons.badge_outlined),


            const SizedBox(height: 40),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF800000),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                child: _isLoading 
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text("Save Changes", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF374151), fontSize: 14)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: "Enter $label",
            prefixIcon: Icon(icon, color: Colors.grey[400], size: 20),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            border: OutlineInputBorder( // No border usually
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[200]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF800000)),
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildReadOnlyField(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF9CA3AF), fontSize: 14)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.transparent),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.grey[400], size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(value, style: const TextStyle(color: Color(0xFF6B7280), fontWeight: FontWeight.w500))),
            ],
          ),
        ),
      ],
    );
  }
}
