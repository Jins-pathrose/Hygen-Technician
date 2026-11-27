import 'dart:convert';

class NotificationItem {
  final int id;
  final String title;
  final String body;
  final String notificationType;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? readAt;
  final DateTime? createdAt;

  NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.notificationType,
    required this.data,
    required this.isRead,
    this.readAt,
    this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> parsedData = {};
    final rawData = json['data'];
    if (rawData is Map<String, dynamic>) {
      parsedData = rawData;
    } else if (rawData is Map) {
      parsedData = Map<String, dynamic>.from(rawData);
    } else if (rawData is String && rawData.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawData);
        if (decoded is Map<String, dynamic>) {
          parsedData = decoded;
        } else if (decoded is Map) {
          parsedData = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    return NotificationItem(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      notificationType:
          json['notification_type']?.toString() ??
          json['type']?.toString() ??
          '',
      data: parsedData,
      isRead: json['is_read'] == true,
      readAt:
          json['read_at'] != null
              ? DateTime.tryParse(json['read_at'].toString())
              : null,
      createdAt:
          json['created_at'] != null
              ? DateTime.tryParse(json['created_at'].toString())
              : null,
    );
  }

  NotificationItem copyWith({
    int? id,
    String? title,
    String? body,
    String? notificationType,
    Map<String, dynamic>? data,
    bool? isRead,
    DateTime? readAt,
    DateTime? createdAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      notificationType: notificationType ?? this.notificationType,
      data: data ?? this.data,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class NotificationListResponse {
  final int unreadCount;
  final List<NotificationItem> results;
  final int? count;
  final String? next;
  final String? previous;

  NotificationListResponse({
    required this.unreadCount,
    required this.results,
    this.count,
    this.next,
    this.previous,
  });

  factory NotificationListResponse.fromJson(dynamic json) {
    if (json is List) {
      final items =
          json
              .whereType<Map<String, dynamic>>()
              .map((e) => NotificationItem.fromJson(e))
              .toList();
      final unread = items.where((e) => !e.isRead).length;
      return NotificationListResponse(
        unreadCount: unread,
        results: items,
        count: items.length,
      );
    }

    if (json is Map<String, dynamic> || json is Map) {
      final map = Map<String, dynamic>.from(json as Map);
      final rawResults = map['results'];
      final List<NotificationItem> items = [];
      if (rawResults is List) {
        for (final item in rawResults) {
          if (item is Map) {
            items.add(NotificationItem.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      int unread = int.tryParse(map['unread_count']?.toString() ?? '') ??
          items.where((e) => !e.isRead).length;

      return NotificationListResponse(
        unreadCount: unread,
        results: items,
        count: int.tryParse(map['count']?.toString() ?? '') ?? items.length,
        next: map['next']?.toString(),
        previous: map['previous']?.toString(),
      );
    }

    return NotificationListResponse(unreadCount: 0, results: []);
  }
}
