/// Home screen — the primary dashboard after successful login.
///
/// Displays a glassmorphic header with the student/faculty profile,
/// a live canteen occupancy card with real-time crowd data from the
/// [WebSocketService], and quick-action cards for slot booking and
/// menu browsing. Hosts a bottom navigation bar that switches between
/// the home feed, order history, and profile tabs.
///
/// Polls the backend queue status every 60 seconds as a WebSocket fallback.
import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'profile_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart';
import 'menu_screen.dart';
import 'slot_selection_screen.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int currentIndex = 0;
  
  // Colors from design
  static const Color primaryColor = Color(0xFF800000);
  static const Color backgroundLight = Color(0xFFF8F5F5);
  static const Color warningColor = Color(0xFFEAB308); // yellow-500
  static const Color warningText = Color(0xFFCA8A04); // yellow-600

  // Placeholder user data
  final String userName = "Nishanth";
  final String userBranch = "B.Tech CSE • Year 3";
  final String userProfileImage = "https://lh3.googleusercontent.com/aida-public/AB6AXuDsQvsDQzeti3boGQviLVOLWqMQXb1nVIN0HlUHS9ujrGZ0W323nTs9X0T9MijH7xv9GmvcOQCKwFyFs5jZY_dZPwjA56ezciOFCghQCgIA_AYQTvAVeKHfIK28VCVI7atXUIwFcqjByJpJs-bgEe6kbmlJaPXdarFLY84CVekdEEuWvV8-gcjy7sh3bTg9PU9Fk32MO15bi8omnWR06nqHR1RgtFIHBkGCSsXLer5sZNQRei_C8LlQW7SAbpGbqmAqLjjjLDV0JcXg";

  // State variables for Home header
  String studentName = "Nishanth";
  String studentCourse = "B.Tech CSE - 3rd Year"; // Default
  String profileImage = "https://lh3.googleusercontent.com/aida-public/AB6AXuDyRto1n-IWcSwqPo5sH4yIoQCvKiNJ0uiJSnmMy_WCYdWTJGf2-jy3XiNXxV-5MXeISIsTMfm5AC_1JXBS6cX4sSLBJ76IvB7c8dxfKXlnfaPUbKxBY0UedZS387P5vg0dqM7BhwdseIUTzFXSr1kjw8X5tea7mxt6gTCq9EEOdRRMnnHkqA3L_xxyvvnFu-qaxclh0cfDbRjC-HcHSgr3llyIO0hCV2hpJGdcfHCRWXuxI9x3JrMWLHH6knPGQRJSFyfHwUxnhuyN";
  String userRole = "student";

  // Real-time Queue Status
  Map<String, dynamic>? _queueStatus;
  bool _isQueueLoading = false;
  DateTime _lastUpdate = DateTime.now();
  late final StreamSubscription _wsSubscription;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _fetchQueueStatus();
    
    // Connect to WebSocket and listen for updates
    webSocketService.connect();
    _wsSubscription = webSocketService.messages.listen((message) {
      if (message['type'] == 'queue_update' || message['type'] == 'token_served') {
        _fetchQueueStatus();
      }
    });

    // Fallback polling every 60 seconds
    _pollingTimer = Timer.periodic(const Duration(seconds: 60), (_) => _fetchQueueStatus());
  }

  @override
  void dispose() {
    _wsSubscription.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchQueueStatus() async {
    if (!mounted) return;
    setState(() => _isQueueLoading = true);
    try {
      final status = await ApiService.getQueueStatus();
      if (mounted) {
        setState(() {
          _queueStatus = status;
          _lastUpdate = DateTime.now();
          _isQueueLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isQueueLoading = false);
      print("Error fetching queue status: $e");
    }
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      studentName = prefs.getString('student_name') ?? "Nishanth";
      userRole = prefs.getString('user_role') ?? "student";
      
      if (userRole == "faculty") {
        studentCourse = "Faculty Member | Amrita Vishwa Vidyapeetham";
      } else {
        String course = prefs.getString('student_course') ?? "B.Tech CSE";
        String batch = prefs.getString('student_batch') ?? "2021 - 2025 (3rd Year)";
        studentCourse = "$course | $batch";
      }
      
      profileImage = prefs.getString('profile_image') ?? profileImage;
    });
  }

  void _onBottomNavTapped(int index) {
    setState(() {
      currentIndex = index;
    });
    // Refresh data if switching to Home
    if (index == 0) {
      _loadUserData();
      _fetchQueueStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, // For floating bottom nav
      body: Container(
        decoration: const BoxDecoration(
          color: backgroundLight,
          // image: DecorationImage(
          //   image: NetworkImage("https://www.transparenttextures.com/patterns/cubes.png"),
          //   opacity: 0.05,
          //   fit: BoxFit.cover,
          // ),
        ),
        child: Stack(
          children: [
            // Background Gradients (Consistent across tabs)
            Positioned(
              top: -100,
              right: -100,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primaryColor.withOpacity(0.08),
                  boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.08), blurRadius: 100)]
                ),
              ),
            ),
            Positioned(
              bottom: -100,
              left: -100,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primaryColor.withOpacity(0.05),
                  boxShadow: [BoxShadow(color: primaryColor.withOpacity(0.05), blurRadius: 100)]
                ),
              ),
            ),

            // Main Content Switcher
            IndexedStack(
              index: currentIndex,
              children: [
                // 0: Home Content
                _buildHomeContent(),
                
                // 1: History Screen
                const HistoryScreen(),
                
                // 2: Profile Screen
                const ProfileScreen(),
              ],
            ),
            
            // Floating Bottom Navigation
            Positioned(
              bottom: 24,
              left: 20,
              right: 20,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: Colors.white.withOpacity(0.6)),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10)),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildNavItem(Icons.home_filled, "Home", currentIndex == 0, 0),
                        _buildNavItem(Icons.receipt_long_outlined, "Orders", currentIndex == 1, 1),
                        _buildNavItem(Icons.person_outline, "Profile", currentIndex == 2, 2),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return CustomScrollView(
      slivers: [
        // Glassmorphism Header
        SliverAppBar(
          expandedHeight: 100,
          floating: true,
          pinned: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          flexibleSpace: ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                color: Colors.white.withOpacity(0.6),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                alignment: Alignment.bottomCenter,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: primaryColor, width: 2),
                                image: DecorationImage(
                                  image: NetworkImage(profileImage),
                                  fit: BoxFit.cover,
                                  onError: (obj, stack) {}, 
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Good Afternoon, $studentName",
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF181010),
                                height: 1.2,
                              ),
                            ),
                            Text(
                              studentCourse,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: primaryColor.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.notifications_outlined, color: Color(0xFF181010), size: 24),
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Live Crowd Status Card
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          sliver: SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.6),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.3)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Canteen Occupancy",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF181010),
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.circle, size: 8, color: (() {
                                      final count = _queueStatus?['total_in_queue'] ?? 0;
                                      if (count < 50) return Colors.green;
                                      if (count < 150) return warningColor;
                                      return Colors.red;
                                    })()),
                                    const SizedBox(width: 8),
                                    Text(
                                      (() {
                                        final count = _queueStatus?['total_in_queue'] ?? 0;
                                        if (count < 50) return "Quiet";
                                        if (count < 150) return "Moderate Crowd";
                                        if (count < 220) return "Busy";
                                        return "Near Full Capacity";
                                      })(),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: (() {
                                          final count = _queueStatus?['total_in_queue'] ?? 0;
                                          if (count < 50) return Colors.green.shade700;
                                          if (count < 150) return warningText;
                                          return Colors.red.shade700;
                                        })(),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: primaryColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                "LIVE",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              "${_queueStatus?['total_in_queue'] ?? '0'} People",
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: primaryColor,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                "~${_queueStatus?['estimated_wait_minutes'] ?? '0'} min wait time",
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF8D5E5E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Progress Bar
                        Container(
                          height: 12,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (() {
                              final count = _queueStatus?['total_in_queue'] ?? 0;
                              // Assume capacity of 250 for progress bar
                              double factor = count / 250.0;
                              return factor.clamp(0.05, 1.0);
                            })(),
                            child: Container(
                              decoration: BoxDecoration(
                                color: primaryColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.schedule, size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              "Updated ${DateTime.now().difference(_lastUpdate).inMinutes} minutes ago",
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                            if (_isQueueLoading) ...[
                              const SizedBox(width: 8),
                              const SizedBox(
                                width: 10,
                                height: 10,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 24)),

        // Quick Actions Title
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(left: 20, bottom: 16),
            child: Text(
              "Quick Actions",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF181010),
              ),
            ),
          ),
        ),

        // Quick Actions Grid
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
            ),
            delegate: SliverChildListDelegate([
              _buildActionCard(
                icon: Icons.confirmation_number_outlined,
                title: "Choose Slot",
                subtitle: "Reserve your spot",
                onTap: () async {
                   final result = await Navigator.push(
                     context, 
                     MaterialPageRoute(builder: (_) => const SlotSelectionScreen())
                   );
                   
                   if (result != null && result is Map) {
                     // Slot Selected, Go to Menu
                     if (context.mounted) {
                       Navigator.push(
                         context,
                         MaterialPageRoute(
                           builder: (_) => MenuScreen(
                             slotId: result['slot']['id'],
                             slotName: "${result['slot']['start_time']} - ${result['slot']['end_time']}",
                             slotStartTime: result['slot_start_time'] as String?,
                             date: result['date'],
                             numberOfPeople: result['number_of_people'],
                           )
                         )
                       );
                     }
                   }
                },
              ),
              _buildActionCard(
                icon: Icons.restaurant_menu_outlined,
                title: "View Menu",
                subtitle: "Today's specials",
                onTap: () {
                   Navigator.push(context, MaterialPageRoute(builder: (_) => const MenuScreen()));
                },
              ),
            ]),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 160)), // Bottom padding for nav
      ],
    );
  }

  Widget _buildActionCard({required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.6),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.3)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: primaryColor, size: 28),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF181010),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: primaryColor.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isActive, int index) {
    return GestureDetector(
      onTap: () => _onBottomNavTapped(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
           color: isActive ? primaryColor.withOpacity(0.1) : Colors.transparent,
           borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isActive ? primaryColor : Colors.grey,
              size: 24,
            ),
            if (isActive) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
