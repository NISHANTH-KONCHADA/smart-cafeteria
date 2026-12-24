/// Student/Faculty profile screen.
///
/// Displays the user's personal information (name, email, register number,
/// phone, course/batch) loaded from [SharedPreferences]. Includes
/// preference toggles (notifications, language, theme) and support links.
/// The edit button navigates to [EditProfileScreen] for updating details.
/// Logout clears the stored token via [ApiService.logout].
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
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
  String profileImage = "";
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
      profileImage = prefs.getString('profile_image') ?? "";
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

  Future<void> _openEditProfile() async {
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadUserData,
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            // Header
            Container(
              width: double.infinity,
              color: AppColors.primary,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SizedBox(width: 40),
                          Text(
                            "Account",
                            style: AppTextStyles.heading.copyWith(
                              color: AppColors.textOnPrimary,
                              fontSize: 17,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined,
                                color: AppColors.textOnPrimary, size: 20),
                            onPressed: _openEditProfile,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // Avatar
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          CircleAvatar(
                            radius: 48,
                            backgroundColor: Colors.white.withOpacity(0.2),
                            backgroundImage: profileImage.isNotEmpty
                                ? NetworkImage(profileImage)
                                : null,
                            child: profileImage.isEmpty
                                ? Text(
                                    name.isNotEmpty && name != "Loading..."
                                        ? name[0].toUpperCase()
                                        : 'S',
                                    style: AppTextStyles.display.copyWith(
                                      color: AppColors.textOnPrimary,
                                      fontSize: 36,
                                    ),
                                  )
                                : null,
                          ),
                          Positioned(
                            bottom: 4, right: 4,
                            child: Container(
                              width: 18, height: 18,
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: AppColors.primary, width: 2),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        name,
                        style: AppTextStyles.title.copyWith(
                          color: AppColors.textOnPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        registerNo,
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (course.isNotEmpty ? course : 'Member').toUpperCase(),
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withOpacity(0.7),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Content cards
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
              child: Column(
                children: [
                  // Personal Details Card
                  _buildSectionCard(
                    title: "PERSONAL DETAILS",
                    children: [
                      _buildDetailRow(Icons.email_outlined, "EMAIL ADDRESS", email),
                      _buildDetailRow(Icons.phone_outlined, "PHONE", phone.isEmpty ? 'Not set' : phone),
                      _buildDetailRow(Icons.calendar_today_outlined,
                          userRole == "faculty" ? "DEPARTMENT / ORG" : "YEAR / BATCH",
                          batch.isEmpty ? '—' : batch),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Preferences Card
                  _buildSectionCard(
                    title: "PREFERENCES",
                    children: [
                      _buildSwitchRow(Icons.notifications_outlined,
                          "Notifications", notificationsEnabled,
                          (val) => setState(() => notificationsEnabled = val)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Support Card
                  _buildSectionCard(
                    title: "SUPPORT",
                    children: [
                      _buildNavRow(Icons.message_outlined, "Get in Touch",
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(
                                builder: (_) => const ContactScreen()));
                          }),
                      _buildNavRow(Icons.privacy_tip_outlined, "Terms & Privacy",
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(
                                builder: (_) => const TermsScreen()));
                          }),
                    ],
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    child: AppButton(
                      label: 'Logout',
                      icon: Icons.logout,
                      variant: AppButtonVariant.outline,
                      onPressed: () async {
                        await ApiService.logout();
                        if (context.mounted) {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 120), // Bottom padding for nav bar
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: AppSpacing.xs),
            child: Text(
              title,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildIconBox(IconData icon) {
    return Container(
      width: 40, height: 40,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Icon(icon, color: AppColors.textSecondary, size: 20),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: AppTextStyles.bodyStrong,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchRow(IconData icon, String label, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              _buildIconBox(icon),
              const SizedBox(width: AppSpacing.md),
              Text(label, style: AppTextStyles.bodyStrong),
            ],
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.primary,
            activeTrackColor: AppColors.primarySoft,
          ),
        ],
      ),
    );
  }

  Widget _buildNavRow(IconData icon, String label, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: InkWell(
        onTap: onTap ?? () {},
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                _buildIconBox(icon),
                const SizedBox(width: AppSpacing.md),
                Text(label, style: AppTextStyles.bodyStrong),
              ],
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}
