/// Home screen — the primary dashboard after successful login.
///
/// Displays a clean header with the student/faculty profile, a live
/// cafeteria occupancy card with real-time crowd data from the
/// [WebSocketService], and quick-action cards for slot booking and
/// menu browsing. Hosts a bottom navigation bar that switches between
/// the home feed, order history, and profile tabs.
///
/// Polls the backend queue status every 60 seconds as a WebSocket fallback.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'profile_screen.dart';
import 'history_screen.dart';
import 'login_screen.dart';
import 'menu_screen.dart';
import 'slot_selection_screen.dart';
import 'token_screen.dart';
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
  String studentCourse = "";
  String profileImage = "";
  String userRole = "student";

  // Real-time Queue Status
  Map<String, dynamic>? _queueStatus;
  bool _isQueueLoading = false;
  DateTime _lastUpdate = DateTime.now();

  // Active pass / upcoming slot summary
  Map<String, dynamic>? _activeOrder;
  Map<String, dynamic>? _activeToken;
  bool _isActivePassLoading = false;

  late final StreamSubscription _wsSubscription;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _fetchQueueStatus();
    _fetchActivePass();

    // Connect to WebSocket and listen for updates
    webSocketService.connect();
    _wsSubscription = webSocketService.messages.listen((message) {
      final type = message['type'];
      if (type == 'queue_update' || type == 'token_served') {
        _fetchQueueStatus();
        _fetchActivePass();
      } else if (type == 'token_arrived') {
        _fetchActivePass();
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

  Future<void> _fetchActivePass() async {
    if (!mounted) return;
    setState(() => _isActivePassLoading = true);
    try {
      final orders = await ApiService.getMyOrders();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      bool isUpcomingSlot(dynamic order) {
        final slot = order['slot'];
        if (slot is! Map) return false;
        final dateStr = slot['date']?.toString();
        if (dateStr == null || dateStr.isEmpty) return false;
        final slotDate = DateTime.tryParse(dateStr);
        if (slotDate == null) return false;
        final dateOnly = DateTime(slotDate.year, slotDate.month, slotDate.day);
        if (dateOnly.isBefore(today)) return false;
        if (dateOnly.isAfter(today)) return true;
        final endTime = slot['end_time']?.toString();
        if (endTime != null && endTime.length >= 5) {
          final parts = endTime.split(':');
          final h = int.tryParse(parts[0]);
          final m = int.tryParse(parts[1]);
          if (h != null && m != null) {
            final slotEnd = DateTime(now.year, now.month, now.day, h, m);
            return !slotEnd.isBefore(now);
          }
        }
        return true;
      }

      DateTime slotSortKey(dynamic order) {
        final slot = order['slot'];
        if (slot is Map) {
          final dateStr = slot['date']?.toString() ?? '';
          final startStr = slot['start_time']?.toString() ?? '00:00:00';
          final parsed = DateTime.tryParse('${dateStr}T$startStr');
          if (parsed != null) return parsed;
        }
        return DateTime.tryParse(order['created_at']?.toString() ?? '') ?? now;
      }

      final paidOrders = orders
          .where((o) =>
              o is Map &&
              o['status']?.toString().toUpperCase() == 'PAID' &&
              isUpcomingSlot(o))
          .toList()
        ..sort((a, b) => slotSortKey(a).compareTo(slotSortKey(b)));

      Map<String, dynamic>? chosenOrder;
      Map<String, dynamic>? chosenToken;

      for (final raw in paidOrders) {
        final order = Map<String, dynamic>.from(raw as Map);
        final orderId = order['id'];
        if (orderId is int) {
          try {
            final token = await ApiService.getTokenByOrder(orderId);
            final tokenStatus = token['status']?.toString().toUpperCase() ?? '';
            if (tokenStatus == 'SERVED' || tokenStatus == 'NO_SHOW') {
              continue;
            }
            chosenOrder = order;
            chosenToken = token;
            break;
          } catch (_) {
            chosenOrder = order;
            chosenToken = null;
            break;
          }
        }
      }

      if (chosenOrder == null) {
        final pendingOrders = orders
            .where((o) =>
                o is Map &&
                o['status']?.toString().toUpperCase() == 'PENDING' &&
                isUpcomingSlot(o))
            .toList()
          ..sort((a, b) => slotSortKey(a).compareTo(slotSortKey(b)));
        if (pendingOrders.isNotEmpty) {
          chosenOrder = Map<String, dynamic>.from(pendingOrders.first as Map);
        }
      }

      if (mounted) {
        setState(() {
          _activeOrder = chosenOrder;
          _activeToken = chosenToken;
          _isActivePassLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isActivePassLoading = false);
      debugPrint("Error fetching active pass: $e");
    }
  }

  Future<void> _refreshHome() async {
    await Future.wait([_fetchQueueStatus(), _fetchActivePass()]);
  }

  Future<void> _openSlotSelection() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SlotSelectionScreen()),
    );

    if (result != null && result is Map && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MenuScreen(
            slotId: result['slot']['id'],
            slotName:
                "${result['slot']['start_time']} - ${result['slot']['end_time']}",
            slotStartTime: result['slot_start_time'] as String?,
            date: result['date'],
            numberOfPeople: result['number_of_people'],
          ),
        ),
      );
    }
  }

  String _formatSlotTime(String? rawTime) {
    if (rawTime == null || rawTime.isEmpty) return '';
    final parts = rawTime.split(':');
    if (parts.length < 2) return rawTime;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return rawTime;
    return DateFormat('h:mm a').format(DateTime(2000, 1, 1, h, m));
  }

  String _formatSlotSummary(Map<String, dynamic> order) {
    final segments = <String>[];
    final slot = order['slot'];
    if (slot is Map) {
      final dateStr = slot['date']?.toString();
      if (dateStr != null && dateStr.isNotEmpty) {
        final parsed = DateTime.tryParse(dateStr);
        if (parsed != null) {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final slotDay = DateTime(parsed.year, parsed.month, parsed.day);
          if (slotDay == today) {
            segments.add('Today');
          } else if (slotDay == today.add(const Duration(days: 1))) {
            segments.add('Tomorrow');
          } else {
            segments.add(DateFormat('dd MMM').format(slotDay));
          }
        }
      }
      final start = _formatSlotTime(slot['start_time']?.toString());
      final end = _formatSlotTime(slot['end_time']?.toString());
      if (start.isNotEmpty && end.isNotEmpty) {
        segments.add('$start - $end');
      } else if (start.isNotEmpty) {
        segments.add(start);
      }
    }
    final people = (order['number_of_people'] as num?)?.toInt() ?? 1;
    if (people > 1) {
      segments.add('$people guests');
    }
    return segments.join(' · ');
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      studentName = prefs.getString('student_name') ?? "Nishanth";
      userRole = prefs.getString('user_role') ?? "student";

      if (userRole == "faculty") {
        studentCourse = "Faculty Member | Amrita Vishwa Vidyapeetham";
      } else {
        final course = (prefs.getString('student_course') ?? '').trim();
        final batch = (prefs.getString('student_batch') ?? '').trim();
        final parts = [course, batch].where((p) => p.isNotEmpty).toList();
        studentCourse = parts.join(' | ');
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
      _fetchActivePass();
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
      onRefresh: _refreshHome,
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
                        if (studentCourse.isNotEmpty)
                          Text(
                            studentCourse,
                            style: AppTextStyles.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Demo mode indicator banner
          if (ApiService.isDemoMode)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.explore_outlined,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Demo mode · Sample orders & pass',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          await ApiService.logout();
                          if (!mounted) return;
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'Sign in',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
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
                  onTap: _openSlotSelection,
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

          // Active pass / Upcoming slot summary
          const SliverToBoxAdapter(
            child: SectionHeader('Active Pass'),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: _buildActivePassCard(),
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
                  Text('Cafeteria Occupancy', style: AppTextStyles.heading),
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

  Widget _buildActivePassCard() {
    if (_isActivePassLoading && _activeOrder == null) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: const Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text('Checking upcoming slot...', style: AppTextStyles.body),
          ],
        ),
      );
    }

    final order = _activeOrder;
    if (order == null) {
      return AppCard(
        onTap: _openSlotSelection,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
              child: const Icon(
                Icons.event_available_outlined,
                color: AppColors.textMuted,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No active pass',
                    style: AppTextStyles.bodyStrong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Book a slot to get your pickup token',
                    style: AppTextStyles.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      );
    }

    final orderStatus = order['status']?.toString().toUpperCase() ?? 'PENDING';
    final isPaid = orderStatus == 'PAID';
    final tokenNumber = _activeToken?['token_number']?.toString();
    final chipStatus = isPaid
        ? (_activeToken?['status']?.toString().toUpperCase() ?? 'PAID')
        : 'PENDING';
    final slotSummary = _formatSlotSummary(order);
    final subtitle = slotSummary.isNotEmpty
        ? slotSummary
        : (isPaid ? 'Tap to view pickup QR' : 'Payment pending');

    return AppCard(
      onTap: () {
        if (isPaid && order['id'] is int) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TokenScreen(orderId: order['id'] as int),
            ),
          );
        } else {
          _onBottomNavTapped(1);
        }
      },
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isPaid ? AppColors.primarySoft : AppColors.warningSoft,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            child: Icon(
              isPaid ? Icons.qr_code_2_outlined : Icons.schedule_outlined,
              color: isPaid ? AppColors.primary : AppColors.warning,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tokenNumber ?? 'Order #${order['id']}',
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
          ),
          const SizedBox(width: AppSpacing.sm),
          StatusChip(chipStatus),
          const SizedBox(width: AppSpacing.xs),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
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
