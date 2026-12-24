/// Admin screen to view and manage student contact/support queries.
///
/// Fetches all queries from the backend via [ApiService.getAdminContactQueries].
/// Admins can mark individual queries as read — queries are never deleted,
/// just shown with a "Read" badge. Unread queries are highlighted.
import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Admin screen to view student support queries and mark them as read.
class AdminQueriesScreen extends StatefulWidget {
  const AdminQueriesScreen({super.key});

  @override
  State<AdminQueriesScreen> createState() => _AdminQueriesScreenState();
}

class _AdminQueriesScreenState extends State<AdminQueriesScreen> {
  List<dynamic> _queries = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchQueries();
  }

  Future<void> _fetchQueries() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService.getAdminContactQueries();
      if (mounted) {
        setState(() {
          _queries = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _markAsRead(int queryId, int listIndex) async {
    try {
      await ApiService.markQueryAsRead(queryId);
      if (mounted) {
        setState(() {
          _queries[listIndex]['is_read'] = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Marked as read'),
            backgroundColor: const Color(0xFF800000),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  String _formatDate(String? isoDate) {
    if (isoDate == null) return 'Unknown date';
    try {
      final dt = DateTime.parse(isoDate).toLocal();
      final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}, ${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
    } catch (_) {
      return isoDate;
    }
  }

  int get _unreadCount => _queries.where((q) => q['is_read'] == false).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5F5),
      appBar: AppBar(
        title: const Text(
          'Student Queries',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF800000),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!_isLoading && _unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$_unreadCount unread',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchQueries,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF800000)))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text('Failed to load queries', style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(_error!, style: TextStyle(color: Colors.grey[400], fontSize: 12), textAlign: TextAlign.center),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _fetchQueries,
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF800000), foregroundColor: Colors.white),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _queries.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[300]),
                          const SizedBox(height: 16),
                          Text('No queries yet', style: TextStyle(color: Colors.grey[500], fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('Student queries will appear here', style: TextStyle(color: Colors.grey[400], fontSize: 13)),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _fetchQueries,
                      color: const Color(0xFF800000),
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _queries.length,
                        itemBuilder: (context, index) {
                          final q = _queries[index];
                          final bool isRead = q['is_read'] == true;
                          return _buildQueryCard(q, index, isRead);
                        },
                      ),
                    ),
    );
  }

  Widget _buildQueryCard(dynamic q, int index, bool isRead) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isRead
            ? Border.all(color: Colors.grey[200]!)
            : Border.all(color: const Color(0xFF800000).withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isRead ? 0.03 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: name, badge, date
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isRead
                        ? Colors.grey[100]
                        : const Color(0xFF800000).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person,
                    color: isRead ? Colors.grey[400] : const Color(0xFF800000),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        q['name'] ?? 'Unknown',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: isRead ? Colors.grey[600] : const Color(0xFF1F2937),
                        ),
                      ),
                      Text(
                        q['email'] ?? '',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
                // Read/Unread badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isRead
                        ? Colors.grey[100]
                        : const Color(0xFF800000).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isRead ? 'Read' : 'Unread',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isRead ? Colors.grey[500] : const Color(0xFF800000),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),

            // Query text
            Text(
              q['query_text'] ?? '',
              style: TextStyle(
                fontSize: 14,
                color: isRead ? Colors.grey[500] : const Color(0xFF374151),
                height: 1.5,
              ),
            ),

            const SizedBox(height: 12),

            // Bottom row: date + button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.schedule, size: 13, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(q['created_at']),
                      style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                    ),
                  ],
                ),
                if (!isRead)
                  TextButton.icon(
                    onPressed: () => _markAsRead(q['id'], index),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text('Mark as Read'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF800000),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                  )
                else
                  Row(
                    children: [
                      Icon(Icons.check_circle, size: 14, color: Colors.green[400]),
                      const SizedBox(width: 4),
                      Text('Marked as read', style: TextStyle(fontSize: 11, color: Colors.green[400])),
                    ],
                  ),
              ],
            ),

            // Phone if available
            if (q['phone'] != null && q['phone'].toString().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Icon(Icons.phone, size: 13, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    Text(q['phone'], style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
