/// Student/Faculty profile screen.
///
/// Displays the user's personal information (name, email, register number,
/// phone, course/batch) loaded from [SharedPreferences]. Includes
/// preference toggles (notifications, language, theme) and support links.
/// The edit button navigates to [EditProfileScreen] for updating details.
/// Logout clears the stored token via [ApiService.logout].
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'edit_profile_screen.dart';
import 'contact_screen.dart';
import 'terms_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String name = "Loading...";
  String email = "Loading...";
  String registerNo = "Loading...";
  String phone = "Loading...";
  String course = "B.Tech CSE";
  String batch = "2021 - 2025";
  String profileImage = "https://lh3.googleusercontent.com/aida-public/AB6AXuDyRto1n-IWcSwqPo5sH4yIoQCvKiNJ0uiJSnmMy_WCYdWTJGf2-jy3XiNXxV-5MXeISIsTMfm5AC_1JXBS6cX4sSLBJ76IvB7c8dxfKXlnfaPUbKxBY0UedZS387P5vg0dqM7BhwdseIUTzFXSr1kjw8X5tea7mxt6gTCq9EEOdRRMnnHkqA3L_xxyvvnFu-qaxclh0cfDbRjC-HcHSgr3llyIO0hCV2hpJGdcfHCRWXuxI9x3JrMWLHH6knPGQRJSFyfHwUxnhuyN";
  String userRole = "student";
  
  bool notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load from SharedPreferences first (instant)
    setState(() {
      name = prefs.getString('student_name') ?? "Loading...";
      email = prefs.getString('email') ?? "Loading...";
      registerNo = prefs.getString('register_no') ?? "";
      userRole = prefs.getString('user_role') ?? "student";
      phone = prefs.getString('student_phone') ?? "";
      course = prefs.getString('student_course') ?? "";
      batch = prefs.getString('student_batch') ?? "";
      profileImage = prefs.getString('profile_image') ?? profileImage;
    });

    // Then fetch fresh data from the database
    try {
      final profile = await ApiService.getProfile();
      if (mounted) {
        setState(() {
          name = profile['name'] ?? name;
          email = profile['email'] ?? email;
          registerNo = profile['register_no'] ?? registerNo;
          phone = profile['phone'] ?? '';
          course = profile['course'] ?? '';
          batch = profile['batch'] ?? '';
          userRole = profile['role'] ?? userRole;
          if (profile['profile_image'] != null) {
            profileImage = profile['profile_image'];
          }
        });

        // Unconditionally update SharedPreferences with database truth
        await prefs.setString('student_name', name);
        await prefs.setString('email', email);
        await prefs.setString('student_phone', phone);
        await prefs.setString('student_course', course);
        await prefs.setString('student_batch', batch);
        if (profileImage.startsWith('http')) {
          await prefs.setString('profile_image', profileImage);
        }
      }
    } catch (e) {
      // Silently fall back to SharedPreferences data
      debugPrint('Failed to load profile from API: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5F5), // background-light
      body: RefreshIndicator(
        onRefresh: _loadUserData,
        color: const Color(0xFF800000),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
          children: [
            // Header Section with Gradient and Curve
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                // Gradient Background
                Container(
                  height: 340, // Increased height to prevent text overlap
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF800000), Color(0xFF4A0000)], // Maroon to Darker Maroon
                    ),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(48)),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, left: 24, right: 24),
                      child: Column(
                        children: [
                          // Header Nav
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Empty container or SizedBox to balance if needed, or nothing if we want "Account" left aligned?
                              // Design had it centered or spaceBetween. User said "Remove unnecessary button".
                              // Let's keep "Account" title but remove the back button.
                              // If we remove back button, we might want to center the title or keep it left?
                              // Let's just remove the back button container.
                              const SizedBox(width: 40), // Placeholder to balance the Edit button if we want Title centered
                              
                              const Text(
                                "Account",
                                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              
                              Container(
                                width: 40, height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.white, size: 20),
                                  onPressed: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EditProfileScreen(
                                          currentName: name,
                                          currentPhone: phone,
                                          currentCourse: course,
                                          currentBatch: batch,
                                          currentImage: profileImage,
                                          currentEmail: email,
                                          currentRegNo: registerNo,
                                        ),
                                      ),
                                    );
                                    
                                    if (result == true) {
                                      _loadUserData(); // Refresh data
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 20), // Spacing before profile info starts
                          
                          // Profile Image (Centered in header initially, then we overlap)
                          // Actually design shows it centered and overlapping the bottom edge.
                          
                          // Let's put the textual info here inside the header as per design? 
                          // Design: Image overlaps the TOP of the Stack, but title/text is BELOW image.
                          // Wait, design: Image is inside the header visual area? 
                          // No, look: Image is centered. Text "Nishanth" is below image. Background curve ends below text? 
                          // No, background curve ends below "Computer Science..." text. 
                          // The "Personal Details" card starts overlapping the header. 
                          
                          // Let's restructure:
                          // Header contains Image + Name + Details.
                          // Overlapping 'Personal Details' card comes NEXT.
                          
                          // Profile Image
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 110, height: 110,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white.withOpacity(0.3), width: 4),
                                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10)],
                                ),
                                child: ClipOval(
                                  child: Image.network(
                                    profileImage,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(color: Colors.grey[300], child: const Icon(Icons.person, size: 50, color: Colors.grey));
                                    },
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 4, right: 4,
                                child: Container(
                                  width: 20, height: 20,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: const Color(0xFF800000), width: 2),
                                  ),
                                ),
                              )
                            ],
                          ),
                          
                          const SizedBox(height: 16),
                          
                          Text(
                            name,
                            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            registerNo,
                            style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            course.toUpperCase(),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7), 
                              fontSize: 10, 
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            
            // Content Section (Overlapping upwards)
            Transform.translate(
              offset: const Offset(0, -20), // Slight overlap if needed, or just margin top
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    // Personal Details Card
                    _buildSectionCard(
                      title: "PERSONAL DETAILS", 
                      children: [
                        _buildDetailRow(Icons.email, "EMAIL ADDRESS", email),
                        _buildDetailRow(Icons.phone, "PHONE", phone), 
                        _buildDetailRow(Icons.calendar_today, userRole == "faculty" ? "DEPARTMENT / ORG" : "YEAR / BATCH", batch),
                      ]
                    ),
                    const SizedBox(height: 16),
                    
                    // Preferences Card
                    _buildSectionCard(
                      title: "PREFERENCES",
                      children: [
                        _buildSwitchRow(Icons.notifications, "Notifications", notificationsEnabled, (val) => setState(() => notificationsEnabled = val)),

                      ]
                    ),
                    const SizedBox(height: 16),
                    
                    // Support Card
                    _buildSectionCard(
                      title: "SUPPORT",
                      children: [
                        _buildNavRow(Icons.message, "Get in Touch", onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactScreen()));
                        }),
                        _buildNavRow(Icons.privacy_tip, "Terms & Privacy", onTap: () {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsScreen()));
                        }),
                      ]
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Logout Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                           await ApiService.logout();
                           if (context.mounted) {
                             Navigator.of(context).pushAndRemoveUntil(
                               MaterialPageRoute(builder: (_) => const LoginScreen()),
                               (route) => false,
                             );
                           }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF800000),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 8,
                          shadowColor: const Color(0xFF800000).withOpacity(0.4),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.logout, size: 20),
                            SizedBox(width: 8),
                            Text("Logout Account", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 200), // Bottom padding for nav bar
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ), // Close RefreshIndicator
    ); // Close Scaffold
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9), // Glass-ish
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16, left: 4),
            child: Text(
              title,
              style: const TextStyle(
                color: Color(0xFF800000), // Primary
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
          ...children.map((child) => Padding(
            padding: const EdgeInsets.only(bottom: 16), // Spacing between items
            child: child,
          )).toList(),
        ],
      ),
    );
  }

  Widget _buildIconBox(IconData icon) {
    return Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6), // Slate-100 equivalent or similar
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: const Color(0xFF4B5563), size: 20), // Slate-600
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF800000).withOpacity(0.08), // Light Maroon
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF800000), size: 18),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label, 
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.5) // Slate-500
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1F2937)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchRow(IconData icon, String label, bool value, Function(bool) onChanged) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            _buildIconBox(icon),
            const SizedBox(width: 16),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1F2937))),
          ],
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: const Color(0xFF800000),
          activeTrackColor: const Color(0xFF800000).withOpacity(0.2),
        ),
      ],
    );
  }

  Widget _buildNavRow(IconData icon, String label, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap ?? () {},
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFF4B5563), size: 20),
              ),
              const SizedBox(width: 16),
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1F2937))),
            ],
          ),
          const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
        ],
      ),
    );
  }
}
