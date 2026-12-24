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
              primary: Color(0xFF800000), // Header background color
              onPrimary: Colors.white, // Header text color
              onSurface: Color(0xFF1F2937), // Body text color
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
          icon: const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 48),
          title: const Text("Not Enough Seats"),
          content: Text(
            "This slot only has $remaining spots left, but you selected $numberOfPeople people.",
            textAlign: TextAlign.center,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK", style: TextStyle(color: Color(0xFF8B0037))),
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
    String fullDateLabel = isToday ? "Today, ${DateFormat('MMM d').format(selectedDate)}" : DateFormat('EEEE, MMM d').format(selectedDate);

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB), // background-light
      appBar: AppBar(
        title: const Text(
          "Select Time Slot",
          style: TextStyle(color: Color(0xFF181010), fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(4),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              // hover effect simulated
            ),
            child: const Icon(Icons.arrow_back, color: Color(0xFF800000)),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: const Color(0xFF800000).withOpacity(0.1), height: 1.0),
        ),
      ),
      body: Stack(
        children: [
          // Background Pattern
          Positioned.fill(
            child: Opacity(
              opacity: 0.05,
              child: Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: NetworkImage("https://www.transparenttextures.com/patterns/cubes.png"), // Subtle pattern
                    repeat: ImageRepeat.repeat,
                  ),
                  color: const Color(0xFF800000).withOpacity(0.05),
                ),
              ),
            ),
          ),
          
          Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Date Selection / Banner
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF800000).withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "BOOKING FOR",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.0,
                                      color: const Color(0xFF800000).withOpacity(0.7),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    fullDateLabel,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF800000),
                                    ),
                                  ),
                                ],
                              ),
                              ElevatedButton.icon(
                                onPressed: _pickDate,
                                icon: const Icon(Icons.calendar_today, size: 14, color: Color(0xFF800000)),
                                label: const Text("Change", style: TextStyle(color: Color(0xFF800000))),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    side: BorderSide(color: const Color(0xFF800000).withOpacity(0.2)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      
                      // Section Title
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text(
                          "AVAILABLE SLOTS",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                      
                      // Slots List
                      isLoading 
                          ? const Padding(
                              padding: EdgeInsets.all(40.0),
                              child: Center(child: CircularProgressIndicator(color: Color(0xFF800000))),
                            )
                          : slots.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.all(40.0),
                                  child: Center(child: Text("No slots available for $dateLabel", style: TextStyle(color: Colors.grey[500]))),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120), // 120 bottom pad for footer
                                  physics: const NeverScrollableScrollPhysics(), // Scroll handled by parent
                                  shrinkWrap: true,
                                  itemCount: slots.length,
                                  separatorBuilder: (context, index) => const SizedBox(height: 12),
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
          
          // Sticky Footer
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 24,
                    offset: const Offset(0, -8),
                  )
                ],
                border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.1))),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Selected Info & Guests
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Selected Slot:", style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                          const SizedBox(height: 2),
                          Text(
                            selectedSlot != null 
                              ? "${selectedSlot!['start_time'].substring(0,5)} - ${selectedSlot!['end_time'].substring(0,5)}"
                              : "None selected",
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF800000), fontSize: 14),
                          ),
                        ],
                      ),
                      // Compact Guest Counter
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.withOpacity(0.2)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: selectedSlot != null && numberOfPeople > 1 
                                  ? () => setState(() => numberOfPeople--) 
                                  : null,
                              child: Icon(Icons.remove_circle, size: 20, color: selectedSlot != null && numberOfPeople > 1 ? Colors.grey[600] : Colors.grey[300]),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "$numberOfPeople Guests", 
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))
                            ),
                            const SizedBox(width: 8),
                             InkWell(
                              onTap: selectedSlot != null && numberOfPeople < 6 
                                  ? () => setState(() => numberOfPeople++) 
                                  : null,
                              child: Icon(Icons.add_circle, size: 20, color: selectedSlot != null && numberOfPeople < 6 ? const Color(0xFF800000) : Colors.grey[300]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Confirm Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: selectedSlot != null ? _confirmSelection : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF800000),
                        disabledBackgroundColor: Colors.grey[300],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 5,
                        shadowColor: const Color(0xFF800000).withOpacity(0.3),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Text("Confirm Slot", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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

    // Styles
    Color borderColor = Colors.grey.withOpacity(0.2);
    Color bgColor = Colors.white;
    Color textColor = const Color(0xFF1F2937);
    Widget statusWidget;

    if (isFull) {
       bgColor = const Color(0xFFF9FAFB).withOpacity(0.6); // Grayish
       textColor = Colors.grey;
       statusWidget = Row(children: [
         Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.grey, shape: BoxShape.circle)),
         const SizedBox(width: 6),
         const Text("Sold Out", style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Colors.grey)),
       ]);
    } else if (isSelected) {
       borderColor = const Color(0xFF800000);
       bgColor = const Color(0xFF800000).withOpacity(0.05);
       textColor = const Color(0xFF800000); // Primary
       statusWidget = Row(children: [
         Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
         const SizedBox(width: 6),
         Text("Available - $remaining seats left", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green[700])),
       ]);
    } else {
       // Default Available
       borderColor = Colors.grey.withOpacity(0.2); // Hover would be primary/40
       statusWidget = Row(children: [
         Container(width: 8, height: 8, decoration: BoxDecoration(color: isAlmostFull ? Colors.orange : Colors.green, shape: BoxShape.circle)),
         const SizedBox(width: 6),
         Text(
           isAlmostFull ? "Almost Full" : "Available - $remaining seats left", 
           style: TextStyle(
             fontSize: 12, 
             fontWeight: FontWeight.w500, 
             color: isAlmostFull ? Colors.orange[800] : Colors.green[700]
           )
         ),
       ]);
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
          // Add subtle hover/active shadow?
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timeRange,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                      color: textColor,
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
                        ? Colors.red.shade700
                        : level == 'MODERATE'
                            ? Colors.orange.shade700
                            : Colors.green.shade700;
                    final Color badgeBg = level == 'HIGH'
                        ? Colors.red.shade50
                        : level == 'MODERATE'
                            ? Colors.orange.shade50
                            : Colors.green.shade50;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: badgeColor.withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(emoji, style: const TextStyle(fontSize: 12)),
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
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            
            // Icon
            if (isFull)
              const Icon(Icons.lock_outline, color: Colors.grey)
            else if (isSelected)
               Container(
                 width: 24, height: 24,
                 decoration: BoxDecoration(
                   shape: BoxShape.circle,
                   border: Border.all(color: const Color(0xFF800000), width: 2),
                 ),
                 child: Center(
                   child: Container(
                     width: 12, height: 12, 
                     decoration: const BoxDecoration(color: Color(0xFF800000), shape: BoxShape.circle),
                   ),
                 ),
               )
            else
               Container(
                 width: 24, height: 24,
                 decoration: BoxDecoration(
                   shape: BoxShape.circle,
                   border: Border.all(color: Colors.grey[300]!, width: 2),
                 ),
               ),
          ],
        ),
      ),
    );
  }

  Widget _buildCounterButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: const Color(0xFF1F2937)),
      ),
    );
  }
}
