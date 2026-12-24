/// Slot selection screen for booking a cafeteria pickup time.
///
/// Lets students choose a date (today or up to 7 days ahead), view
/// available time slots with remaining capacity, and select a guest count.
/// Integrates ML-predicted crowd-level badges per slot via [ApiService.getSlotCrowd].
///
/// Returns a result map with `slot`, `date`, `number_of_people`, and
/// `slot_start_time` to the calling [HomeScreen] navigator.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import '../services/api_service.dart';

class SlotSelectionScreen extends StatefulWidget {
  const SlotSelectionScreen({super.key});

  @override
  State<SlotSelectionScreen> createState() => _SlotSelectionScreenState();
}

class _SlotSelectionScreenState extends State<SlotSelectionScreen> {
  DateTime selectedDate = DateTime.now();
  List<dynamic> slots = [];
  bool isLoading = true;

  // Selected slot and number of people
  Map<String, dynamic>? selectedSlot;
  int numberOfPeople = 1;

  // ML Crowd data: slot_key -> crowd info
  Map<String, dynamic> _crowdBySlotKey = {};

  static const _slotTimeMap = {
    '07': 'BK',
    '08': 'BK',
    '09': 'BK',
    '10': 'BK',
    '12': 'LN',
    '13': 'LN',
    '14': 'LN',
    '15': 'LN',
    '16': 'SN',
    '17': 'SN',
    '18': 'DN',
    '19': 'DN',
    '20': 'DN',
  };

  @override
  void initState() {
    super.initState();
    _fetchSlots();
  }

  Future<void> _fetchSlots() async {
    setState(() {
      isLoading = true;
      selectedSlot = null;
    });
    try {
      String dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
      final results = await Future.wait([
        ApiService.getAvailableSlots(dateStr),
        ApiService.getSlotCrowd(dateStr),
      ]);
      final slotsData  = results[0] as List<dynamic>;
      final crowdData  = results[1] as Map<String, dynamic>;
      final crowdSlots = (crowdData['slots'] as List<dynamic>? ?? []);
      final Map<String, dynamic> byKey = {};
      for (final cs in crowdSlots) {
        byKey[cs['slot_key'] as String] = cs;
      }
      if (mounted) {
        setState(() {
          slots = slotsData;
          _crowdBySlotKey = byKey;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 7)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.textOnPrimary,
              onSurface: AppColors.textPrimary,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != selectedDate) {
      setState(() => selectedDate = picked);
      _fetchSlots();
    }
  }

  void _confirmSelection() {
    if (selectedSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a slot first"))
      );
      return;
    }

    final remaining = selectedSlot!['remaining_capacity'] as int;
    if (remaining < numberOfPeople) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded,
              color: AppColors.warning, size: 40),
          title: const Text("Not Enough Seats"),
          content: Text(
            "This slot only has $remaining spots left, but you selected $numberOfPeople people.",
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            )
          ],
        ),
      );
      return;
    }

    // Return the selection
    Navigator.pop(context, {
      'slot': selectedSlot,
      'date': DateFormat('yyyy-MM-dd').format(selectedDate),
      'number_of_people': numberOfPeople,
      'slot_start_time': selectedSlot!['start_time'], // e.g. "07:30:00"
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isToday = DateUtils.isSameDay(selectedDate, DateTime.now());
    String dateLabel = isToday ? "Today" : DateFormat('EEE, MMM d').format(selectedDate);
    String fullDateLabel = isToday
        ? "Today, ${DateFormat('MMM d').format(selectedDate)}"
        : DateFormat('EEEE, MMM d').format(selectedDate);

    return Scaffold(
      appBar: AppBar(title: const Text("Select Time Slot")),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Date banner
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "BOOKING FOR",
                                style: AppTextStyles.caption.copyWith(
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(fullDateLabel, style: AppTextStyles.heading),
                            ],
                          ),
                          AppButton(
                            label: 'Change',
                            icon: Icons.calendar_today_outlined,
                            expand: false,
                            variant: AppButtonVariant.outline,
                            onPressed: _pickDate,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SectionHeader('Available Slots'),

                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Center(
                        child: CircularProgressIndicator(
                            color: AppColors.primary),
                      ),
                    )
                  else if (slots.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Center(
                        child: Text("No slots available for $dateLabel",
                            style: AppTextStyles.body),
                      ),
                    )
                  else
                    ListView.separated(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md),
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      itemCount: slots.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        return _buildSlotCard(slots[index]);
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),

      // Sticky footer
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(color: AppColors.border),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Selected Slot', style: AppTextStyles.caption),
                      const SizedBox(height: 2),
                      Text(
                        selectedSlot != null
                            ? "${selectedSlot!['start_time'].substring(0, 5)} - ${selectedSlot!['end_time'].substring(0, 5)}"
                            : "None selected",
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: selectedSlot != null
                              ? AppColors.primary
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  // Guest counter
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline,
                              size: 20),
                          color: selectedSlot != null && numberOfPeople > 1
                              ? AppColors.textSecondary
                              : AppColors.textMuted,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                          onPressed: selectedSlot != null && numberOfPeople > 1
                              ? () => setState(() => numberOfPeople--)
                              : null,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          "$numberOfPeople Guests",
                          style: AppTextStyles.bodyStrong,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          color: selectedSlot != null && numberOfPeople < 6
                              ? AppColors.primary
                              : AppColors.textMuted,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                          onPressed: selectedSlot != null && numberOfPeople < 6
                              ? () => setState(() => numberOfPeople++)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Confirm Slot',
                icon: Icons.arrow_forward,
                onPressed: selectedSlot != null ? _confirmSelection : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlotCard(dynamic slot) {
    bool isSelected = selectedSlot != null && selectedSlot!['id'] == slot['id'];
    int remaining = slot['remaining_capacity'];
    bool isFull = remaining <= 0;
    bool isAlmostFull = remaining > 0 && remaining < 10;

    // Format Time
    String startTime = DateFormat('h:mm a').format(DateFormat('HH:mm:ss').parse(slot['start_time']));
    String endTime = DateFormat('h:mm a').format(DateFormat('HH:mm:ss').parse(slot['end_time']));
    String timeRange = "$startTime - $endTime";

    // Status widget
    final Widget statusWidget;
    if (isFull) {
      statusWidget = Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: const BoxDecoration(
                color: AppColors.textMuted, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text("Sold Out", style: AppTextStyles.caption),
        ],
      );
    } else if (isSelected) {
      statusWidget = Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: const BoxDecoration(
                color: AppColors.success, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text("Available - $remaining seats left",
              style: AppTextStyles.caption.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600)),
        ],
      );
    } else {
      final statusColor = isAlmostFull ? AppColors.warning : AppColors.success;
      statusWidget = Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(
                color: statusColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            isAlmostFull ? "Almost Full" : "Available - $remaining seats left",
            style: AppTextStyles.caption.copyWith(color: statusColor),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: isFull ? null : () {
        setState(() {
          selectedSlot = slot;
          // Reset people if current selection is more than capacity (though we check on confirm too)
          if (numberOfPeople > remaining) numberOfPeople = 1;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timeRange,
                    style: AppTextStyles.heading.copyWith(
                      color: isFull ? AppColors.textMuted : AppColors.textPrimary,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  statusWidget,
                  // ── ML Crowd Badge ───────────────────────────────
                  Builder(builder: (_) {
                    final hourStr = slot['start_time']?.toString().substring(0, 2) ?? '';
                    final slotKey = _slotTimeMap[hourStr];
                    final crowd   = slotKey != null ? _crowdBySlotKey[slotKey] : null;
                    if (crowd == null || isFull) return const SizedBox.shrink();
                    final level  = crowd['crowd_level'] as String? ?? 'LOW';
                    final wait   = (crowd['expected_wait_mins'] as num?)?.toDouble() ?? 0.0;
                    final emoji  = crowd['crowd_emoji'] as String? ?? '🟢';
                    final Color badgeColor = level == 'HIGH'
                        ? AppColors.error
                        : level == 'MODERATE'
                            ? AppColors.warning
                            : AppColors.success;
                    final Color badgeBg = level == 'HIGH'
                        ? AppColors.errorSoft
                        : level == 'MODERATE'
                            ? AppColors.warningSoft
                            : AppColors.successSoft;
                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm, vertical: 4),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(emoji, style: const TextStyle(fontSize: 11)),
                            const SizedBox(width: 4),
                            Text(
                              '$level  ·  ~${wait.toStringAsFixed(0)} min wait',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: badgeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),

            // Selection indicator
            if (isFull)
              const Icon(Icons.lock_outline, color: AppColors.textMuted)
            else if (isSelected)
              Container(
                width: 24, height: 24,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                ),
                child: const Icon(Icons.check, size: 16, color: AppColors.textOnPrimary),
              )
            else
              Container(
                width: 24, height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderStrong, width: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
