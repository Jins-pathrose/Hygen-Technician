import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hygen_technician/core/constants/colors.dart';
import '../../data/models/notification_model.dart';

class NotificationItemCard extends StatelessWidget {
  final NotificationItem item;
  final VoidCallback onTap;

  const NotificationItemCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  String _formatTimestamp(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final difference = now.difference(dt);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24 && dt.day == now.day) {
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return 'Today, $hour:$minute $period';
    } else if (difference.inDays < 2) {
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return 'Yesterday, $hour:$minute $period';
    } else {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final month = months[dt.month - 1];
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return '${dt.day} $month ${dt.year}, $hour:$minute $period';
    }
  }

  IconData _getNotificationIcon(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('task') || lower.contains('assigned') || lower.contains('install')) {
      return Icons.assignment_outlined;
    } else if (lower.contains('status') || lower.contains('update')) {
      return Icons.sync_rounded;
    } else if (lower.contains('alert') || lower.contains('urgent')) {
      return Icons.warning_amber_rounded;
    }
    return Icons.notifications_none_rounded;
  }

  Color _getIconColor(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('task') || lower.contains('assigned')) {
      return AppColors.primary;
    } else if (lower.contains('status') || lower.contains('update')) {
      return Colors.orange;
    } else if (lower.contains('alert') || lower.contains('urgent')) {
      return Colors.red;
    }
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final isUnread = !item.isRead;
    final iconColor = _getIconColor(item.notificationType);
    final iconData = _getNotificationIcon(item.notificationType);
    final formattedTime = _formatTimestamp(item.createdAt);

    return Container(
      decoration: BoxDecoration(
        color: isUnread ? const Color(0xFFF8FAFF) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnread ? const Color(0xFFC7D2FE) : const Color(0xFFF1F5F9),
          width: isUnread ? 1.2 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: isUnread ? 0.05 : 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Leading Icon in round badge
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    iconData,
                    color: iconColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              item.title.isNotEmpty ? item.title : 'Notification',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: isUnread ? FontWeight.w700 : FontWeight.w600,
                                color: const Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isUnread) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.body,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          height: 1.35,
                          color: isUnread
                              ? const Color(0xFF334155)
                              : const Color(0xFF64748B),
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (formattedTime.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          formattedTime,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: const Color(0xFF94A3B8),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
