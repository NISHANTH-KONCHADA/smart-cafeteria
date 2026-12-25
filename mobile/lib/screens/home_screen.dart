/// Home screen — the primary dashboard after successful login.
///
/// Displays a clean header with the student/faculty profile, a live
/// canteen occupancy card with real-time crowd data from the
/// [WebSocketService], and quick-action cards for slot booking and
/// menu browsing. Hosts a bottom navigation bar that switches between
/// the home feed, order history, and profile tabs.
///
/// Polls the backend queue status every 60 seconds as a WebSocket fallback.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'profile_screen.dart';
import 'history_screen.dart';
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

  // State variables for Home header
  String studentName = "Nishanth";
  String studentCourse = "B.Tech CSE - 3rd Year"; // Default
  String profileImage = "";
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
      debugPrint("Error fetching queue status: $e");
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

      profileImage = prefs.getString('profile_image') ?? "";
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

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  int get _queueCount => (_queueStatus?['total_in_queue'] as num?)?.toInt() ?? 0;
  String get _waitTime => (_queueStatus?['estimated_wait_minutes'] ?? '0').toString();

  (String label, Color color) get _crowdStatus {
    final count = _queueCount;
    if (count < 50) return ('Quiet', AppColors.success);
    if (count < 150) return ('Moderate', AppColors.warning);
    if (count < 220) return ('Busy', AppColors.warning);
    return ('Near full', AppColors.error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: [
          _buildHomeContent(),
          const HistoryScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(
            AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(Icons.home_outlined, Icons.home, 'Home', 0),
                _buildNavItem(Icons.receipt_long_outlined, Icons.receipt_long,
                    'Orders', 1),
                _buildNavItem(Icons.person_outline, Icons.person, 'Profile', 2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
      IconData icon, IconData activeIcon, String label, int index) {
    final isActive = currentIndex == index;
    return GestureDetector(
      onTap: () => _onBottomNavTapped(index),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? AppColors.primary : AppColors.textMuted,
              size: 24,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return RefreshIndicator(
      onRefresh: _fetchQueueStatus,
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.lg, AppSpacing.md, 0),
              child: Row(
                children: [
                  _buildAvatar(),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_greeting()}, ${studentName.split(' ').first}',
                          style: AppTextStyles.heading,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(studentCourse,
                            style: AppTextStyles.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Live occupancy card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
              child: _buildOccupancyCard(),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),

          // Quick actions
          const SliverToBoxAdapter(
            child: SectionHeader('Quick Actions'),
          ),
          SliverPadding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            sliver: SliverGrid(
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.md,
                mainAxisExtent: 140,
              ),
              delegate: SliverChildListDelegate([
                _buildActionCard(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Choose Slot',
                  subtitle: 'Reserve your spot',
                  onTap: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SlotSelectionScreen()),
                    );

                    if (result != null && result is Map) {
                      // Slot Selected, Go to Menu
                      if (context.mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MenuScreen(
                              slotId: result['slot']['id'],
                              slotName:
                                  "${result['slot']['start_time']} - ${result['slot']['end_time']}",
                              slotStartTime:
                                  result['slot_start_time'] as String?,
                              date: result['date'],
                              numberOfPeople: result['number_of_people'],
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                _buildActionCard(
                  icon: Icons.restaurant_menu_outlined,
                  title: 'View Menu',
                  subtitle: "Today's specials",
                  onTap: () {
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const MenuScreen()));
                  },
                ),
              ]),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 26,
      backgroundColor: AppColors.primarySoft,
      backgroundImage:
          profileImage.isNotEmpty ? NetworkImage(profileImage) : null,
      child: profileImage.isEmpty
          ? Text(
              studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
              style: AppTextStyles.heading
                  .copyWith(color: AppColors.primary),
            )
          : null,
    );
  }

  Widget _buildOccupancyCard() {
    final (label, color) = _crowdStatus;
    final progress = (_queueCount / 250.0).clamp(0.0, 1.0);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Canteen Occupancy', style: AppTextStyles.heading),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(label, style: AppTextStyles.caption.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      )),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: 4),
                decoration: BoxDecoration(
                  color: _isQueueLoading
                      ? AppColors.surfaceAlt
                      : AppColors.successSoft,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isQueueLoading)
                      const SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(strokeWidth: 1.5),
                      )
                    else
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                    const SizedBox(width: 4),
                    Text(
                      _isQueueLoading ? 'Syncing' : 'Live',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                        fontSize: 10,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$_queueCount',
                style: AppTextStyles.display.copyWith(fontSize: 30),
              ),
              const SizedBox(width: AppSpacing.xs),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('people in queue', style: AppTextStyles.caption),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('~$_waitTime min wait',
                    style: AppTextStyles.caption),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: progress == 0 ? 0.02 : progress,
              minHeight: 6,
              backgroundColor: AppColors.primarySoft,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(Icons.schedule,
                  size: 12, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                'Updated ${DateTime.now().difference(_lastUpdate).inMinutes} min ago',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.heading,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
