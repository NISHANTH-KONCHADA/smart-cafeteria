/// Admin screen to view and manage student contact/support queries.
///
/// Fetches all queries from the backend via [ApiService.getAdminContactQueries].
/// Admins can mark individual queries as read — queries are never deleted,
/// just shown with a "Read" badge. Unread queries are highlighted.
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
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
          const SnackBar(content: Text('Marked as read')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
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
      appBar: AppBar(
        title: const Text('Student Queries'),
        actions: [
          if (!_isLoading && _unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Text(
                    '$_unreadCount unread',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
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
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : _error != null
              ? Center(
                  child: EmptyState(
                    icon: Icons.error_outline,
                    title: 'Failed to load queries',
                    message: _error,
                    action: AppButton(
                      label: 'Retry',
                      expand: false,
                      onPressed: _fetchQueries,
                    ),
                  ),
                )
              : _queries.isEmpty
                  ? const EmptyState(
                      icon: Icons.inbox_outlined,
                      title: 'No queries yet',
                      message: 'Student queries will appear here.',
                    )
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: _fetchQueries,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.md),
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
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: avatar, name/email, badge
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: isRead ? AppColors.surfaceAlt : AppColors.primarySoft,
                child: Icon(
                  Icons.person_outline,
                  color: isRead ? AppColors.textMuted : AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q['name'] ?? 'Unknown',
                      style: AppTextStyles.bodyStrong.copyWith(
                        color: isRead ? AppColors.textSecondary : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      q['email'] ?? '',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                decoration: BoxDecoration(
                  color: isRead ? AppColors.surfaceAlt : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Text(
                  isRead ? 'Read' : 'Unread',
                  style: AppTextStyles.caption.copyWith(
                    color: isRead ? AppColors.textMuted : AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.sm),

          // Query text
          Text(
            q['query_text'] ?? '',
            style: AppTextStyles.body.copyWith(
              color: isRead ? AppColors.textMuted : AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Bottom row: date + action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.schedule,
                      size: 13, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(q['created_at']),
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
              if (!isRead)
                TextButton.icon(
                  onPressed: () => _markAsRead(q['id'], index),
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Mark as Read'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm, vertical: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                )
              else
                Row(
                  children: [
                    const Icon(Icons.check_circle,
                        size: 14, color: AppColors.success),
                    const SizedBox(width: 4),
                    Text('Marked as read',
                        style: AppTextStyles.caption.copyWith(
                            color: AppColors.success)),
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
                  const Icon(Icons.phone_outlined,
                      size: 13, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(q['phone'], style: AppTextStyles.caption),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
