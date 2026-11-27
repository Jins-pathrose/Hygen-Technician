import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hygen_technician/core/constants/colors.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_checklist_page.dart';
import 'package:hygen_technician/features/tasks/presentation/pages/task_detail_page.dart';
import 'package:url_launcher/url_launcher.dart';

class TaskCard extends StatelessWidget {
  final Map<String, dynamic> task;

  const TaskCard({
    super.key,
    required this.task,
  });

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _formatDate(String raw) {
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    return '${_months[d.month - 1]} ${d.day}, ${d.year}';
  }

  static Map<String, dynamic>? _asMap(dynamic val) {
    if (val is Map<String, dynamic>) return val;
    if (val is Map) return Map<String, dynamic>.from(val);
    return null;
  }

  static bool _isValid(String? v) =>
      v != null && v.isNotEmpty && v.toLowerCase() != 'null';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final taskType =
        task['task_type_display']?.toString() ??
        (task['task_type'] == 'site_visit'
            ? 'Site Visit'
            : task['task_type'] == 'installation'
            ? 'Installation'
            : task['task_type'] == 'amc'
            ? 'AMC'
            : task['task_type'] == 'fmc'
            ? 'FMC'
            : task['task_type'] == 'psc'
            ? 'PSC'
            : task['taskType']?.toString() ?? 'Site Visit');

    final status =
        task['status_display']?.toString() ??
        (task['status'] == 'completed'
            ? 'Completed'
            : task['status'] == 'in_progress'
            ? 'In Progress'
            : task['status'] == 'assigned'
            ? 'Assigned'
            : task['status'] == 'not_started'
            ? 'Not Started'
            : task['status'] == 'cancelled'
            ? 'Cancelled'
            : task['status']?.toString() ?? 'Pending');

    final customerDetails = _asMap(task['customer_details']);
    final customer = _asMap(task['customer']);
    final siteDetails = _asMap(task['site_details']);
    final productDetails = _asMap(task['product_details']);
    final product = _asMap(task['product']);
    final scheduleDetails = _asMap(task['schedule_details']);
    final contractDetails = _asMap(task['contract_details']);
    final contract = _asMap(task['contract']);

    final customerName =
        customerDetails?['customer_name']?.toString() ??
        customer?['customer_name']?.toString() ??
        siteDetails?['contact_person']?.toString() ??
        task['customerName']?.toString() ??
        'Customer';

    final customerPhone =
        customerDetails?['contact_number']?.toString() ??
        customerDetails?['phone']?.toString() ??
        customerDetails?['mobile']?.toString() ??
        customerDetails?['mobile_number']?.toString() ??
        customerDetails?['whatsapp_number']?.toString() ??
        customer?['contact_number']?.toString() ??
        customer?['phone']?.toString() ??
        customer?['mobile']?.toString() ??
        customer?['mobile_number']?.toString() ??
        customer?['whatsapp_number']?.toString() ??
        siteDetails?['contact_number']?.toString() ??
        siteDetails?['phone']?.toString() ??
        task['contact_number']?.toString() ??
        task['phone_number']?.toString() ??
        task['mobile_number']?.toString() ??
        task['phone']?.toString() ??
        task['customerPhone']?.toString() ??
        '';

    final customerLandline =
        customerDetails?['phone_number']?.toString() ??
        customer?['phone_number']?.toString() ??
        siteDetails?['landline']?.toString() ??
        '';

    final locationLink =
        siteDetails?['location_link']?.toString() ??
        customerDetails?['location_link']?.toString() ??
        task['location_link']?.toString() ??
        customer?['location_link']?.toString() ??
        (task['site'] is Map
            ? (task['site'] as Map)['location_link']?.toString()
            : null);

    final productName =
        productDetails?['product_name']?.toString() ??
        product?['product_name']?.toString() ??
        task['productName']?.toString() ??
        'Commercial RO System';

    final productCategory =
        productDetails?['category']?.toString() ?? 'Commercial';

    final productItemName =
        productDetails?['item_name']?.toString() ?? productName;

    final itemCode =
        productDetails?['item_code']?.toString() ??
        product?['item_code']?.toString() ??
        '';

    final siteArea = siteDetails?['area']?.toString();
    final city =
        customerDetails?['city']?.toString() ??
        customer?['city']?.toString();
    final country =
        customerDetails?['country']?.toString() ??
        customer?['country']?.toString();
    final locationStr =
        (siteArea != null && siteArea.trim().isNotEmpty)
            ? siteArea
            : [
              city,
              country,
            ].where((s) => s != null && s.trim().isNotEmpty).join(', ');
    final location = locationStr.isNotEmpty ? locationStr : 'Palakkad, Kerala';

    final rawDate =
        task['scheduled_date']?.toString() ??
        scheduleDetails?['scheduled_date']?.toString() ??
        scheduleDetails?['preferred_date']?.toString() ??
        task['date']?.toString() ??
        'Today';
    final date = _formatDate(rawDate);

    final preferredDate =
        scheduleDetails?['preferred_date']?.toString() ??
        task['scheduled_date']?.toString() ??
        date;

    final preferredTime =
        scheduleDetails?['preferred_time']?.toString() ??
        task['preferred_time']?.toString() ??
        '10:00 AM - 12:00 PM';

    final address =
        siteDetails?['villa_flat_no']?.toString() ??
        siteDetails?['address']?.toString() ??
        customerDetails?['address_line1']?.toString() ??
        customerDetails?['address']?.toString() ??
        (locationStr.isNotEmpty ? locationStr : 'Door No. 12/456, Green Valley Apartments, Olavakkode Road, Palakkad, Kerala - 678001');

    final rawTaskId = task['id'] ?? task['task_id'];
    final taskId =
        contractDetails?['contract_code']?.toString() ??
        contract?['contract_code']?.toString() ??
        '#TS${rawTaskId ?? '1025'}';

    Color typeColor;
    Color typeBgColor;
    final lowerType =
        (task['task_type'] ?? taskType).toString().toLowerCase();
    if (lowerType.contains('site_visit') || lowerType.contains('site visit')) {
      typeColor = Colors.blue;
      typeBgColor = Colors.blue.shade50;
    } else if (lowerType.contains('installation')) {
      typeColor = Colors.purple;
      typeBgColor = Colors.purple.shade50;
    } else if (lowerType.contains('amc') || lowerType.contains('fmc')) {
      typeColor = const Color(0xFF0D9488);
      typeBgColor = const Color(0xFFE6FFFA);
    } else {
      typeColor = AppColors.primary;
      typeBgColor = AppColors.primary.withValues(alpha: 0.1);
    }

    Color statusColor;
    Color statusBgColor;
    final lowerStatus = (task['status'] ?? status).toString().toLowerCase();
    if (lowerStatus.contains('completed')) {
      statusColor = AppColors.success;
      statusBgColor = AppColors.successBackground;
    } else if (lowerStatus.contains('progress')) {
      statusColor = Colors.orange;
      statusBgColor = Colors.orange.shade50;
    } else if (lowerStatus.contains('assigned')) {
      statusColor = const Color(0xFF0284C7);
      statusBgColor = const Color(0xFFE0F2FE);
    } else if (lowerStatus.contains('cancelled')) {
      statusColor = Colors.red;
      statusBgColor = Colors.red.shade50;
    } else {
      statusColor = AppColors.warning;
      statusBgColor = AppColors.warningBackground;
    }

    final dynamic rawPoints =
        task['points_earned'] ??
        task['points'] ??
        task['points_details'] ??
        task['earned_points'] ??
        task['base_points'];

    String pointsNumber = '50';
    if (rawPoints is Map) {
      final val =
          rawPoints['points_earned'] ??
          rawPoints['base_points'] ??
          rawPoints['total_points'] ??
          rawPoints['points'] ??
          rawPoints['total'] ??
          rawPoints['value'];
      if (val != null) {
        final numVal = double.tryParse(val.toString());
        if (numVal != null) {
          pointsNumber =
              (numVal == numVal.toInt())
                  ? numVal.toInt().toString()
                  : numVal.toString();
        } else {
          final s =
              val
                  .toString()
                  .replaceAll('+', '')
                  .replaceAll(' Points', '')
                  .replaceAll(' points', '')
                  .trim();
          if (s.isNotEmpty) pointsNumber = s;
        }
      }
    } else if (rawPoints is num) {
      pointsNumber =
          (rawPoints == rawPoints.roundToDouble())
              ? rawPoints.toInt().toString()
              : rawPoints.toString();
    } else if (rawPoints != null) {
      final s =
          rawPoints
              .toString()
              .replaceAll('+', '')
              .replaceAll(' Points', '')
              .replaceAll(' points', '')
              .trim();
      final numVal = double.tryParse(s);
      if (numVal != null) {
        pointsNumber =
            (numVal == numVal.toInt())
                ? numVal.toInt().toString()
                : numVal.toString();
      } else if (s.isNotEmpty) {
        pointsNumber = s;
      }
    }

    final String formattedPoints =
        pointsNumber.startsWith('+') || pointsNumber.startsWith('-')
            ? '$pointsNumber Points'
            : '+$pointsNumber Points';

    final effectiveCustomerPhone = customerPhone.trim();
    final hasPhone = _isValid(effectiveCustomerPhone);

    final effectiveLocationLink =
        (locationLink?.toString().trim() ??
        siteDetails?['location_link']?.toString().trim() ??
        customerDetails?['location_link']?.toString().trim() ??
        task['location_link']?.toString().trim() ??
        '');
    final hasLocationLink = _isValid(effectiveLocationLink);

    final cleanPoints =
        formattedPoints
            .replaceAll(' Points', '')
            .replaceAll(' points', '')
            .trim();
    final isCompleted = status.toLowerCase() == 'completed';
    final showBadge = status.toLowerCase().contains('complete');

    const slate900 = Color(0xFF0F172A);
    const slate600 = Color(0xFF475569);
    const slate400 = Color(0xFF94A3B8);
    const sky = Color(0xFF0284C7);

    void onCardTap() {
      if (isCompleted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder:
                (context) => TaskDetailPage(
                  rawTaskId: rawTaskId,
                  rawTask: task,
                  taskId: taskId,
                  customerName: customerName,
                  customerPhone: customerPhone,
                  customerLandline: customerLandline,
                  productName: productName,
                  productCategory: productCategory,
                  productItemName: productItemName,
                  itemCode: itemCode,
                  taskType: taskType,
                  location: location,
                  date: date,
                  points: cleanPoints,
                  status: status,
                  locationLink: hasLocationLink ? effectiveLocationLink : null,
                ),
          ),
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder:
              (context) => TaskChecklistPage(
                rawTaskId: rawTaskId,
                rawTask: task,
                taskId: taskId,
                customerName: customerName,
                customerPhone:
                    hasPhone ? effectiveCustomerPhone : '+91 98765 43210',
                customerLandline:
                    customerLandline.isNotEmpty
                        ? customerLandline
                        : '+91 484 1234567',
                productName: productName,
                productCategory: productCategory,
                productItemName: productItemName,
                itemCode: itemCode.isNotEmpty ? itemCode : 'PF-D100',
                taskType: taskType,
                location: location,
                date: date,
                preferredDate: preferredDate,
                preferredTime: preferredTime,
                address: address,
                locationLink: hasLocationLink ? effectiveLocationLink : null,
                points: cleanPoints,
                status: status,
                initialStep: status.toLowerCase().contains('progress') ? 1 : 0,
              ),
        ),
      );
    }

    Widget chip(String text, Color fg, Color bg, {double size = 10.5}) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: size,
              height: 1.2,
            ),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1F5F9)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          color: Colors.white,
          child: InkWell(
            onTap: onCardTap,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Accent bar
                  Container(width: 4, color: typeColor),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Row 1: type + status (left) | points badge (right)
                          Row(
                            children: [
                              chip(taskType, typeColor, typeBgColor),
                              const SizedBox(width: 6),
                              chip(status, statusColor, statusBgColor),
                              const Spacer(),
                              if (showBadge)
                                _ScallopBadge(
                                  label:
                                      cleanPoints.startsWith('+') ||
                                              cleanPoints.startsWith('-')
                                          ? cleanPoints
                                          : '+$cleanPoints',
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Row 2: name + phone (left) | call button (right)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      customerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        height: 1.25,
                                        letterSpacing: -0.2,
                                        color: slate900,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.phone_outlined,
                                          size: 12,
                                          color:
                                              hasPhone
                                                  ? AppColors.primary
                                                  : slate400,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child:
                                              hasPhone
                                                  ? InkWell(
                                                    onTap:
                                                        () => _callPhone(
                                                          context,
                                                          effectiveCustomerPhone,
                                                        ),
                                                    child: Text(
                                                      effectiveCustomerPhone,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: GoogleFonts.inter(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color:
                                                            AppColors.primary,
                                                      ),
                                                    ),
                                                  )
                                                  : Text(
                                                    'Mobile: Not available',
                                                    style: GoogleFonts.inter(
                                                      fontSize: 11,
                                                      color: slate400,
                                                      fontStyle:
                                                          FontStyle.italic,
                                                    ),
                                                  ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (hasPhone) ...[
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap:
                                      () => _callPhone(
                                        context,
                                        effectiveCustomerPhone,
                                      ),
                                  customBorder: const CircleBorder(),
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppColors.primary.withValues(
                                        alpha: 0.1,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.call,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),

                          // Product / system
                          Text(
                            productName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              height: 1.3,
                              letterSpacing: -0.1,
                              color: slate600,
                            ),
                          ),

                          // Location link
                          const SizedBox(height: 6),
                          if (hasLocationLink)
                            InkWell(
                              onTap:
                                  () => _openLocationLink(
                                    context,
                                    effectiveLocationLink,
                                  ),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F9FF),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFFBAE6FD),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.near_me_outlined,
                                      size: 13,
                                      color: sky,
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        effectiveLocationLink,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: sky,
                                          decoration: TextDecoration.underline,
                                          decorationColor: sky,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sky,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.open_in_new,
                                            size: 10,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 3),
                                          Text(
                                            'Map',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            Row(
                              children: [
                                const Icon(
                                  Icons.link_off_rounded,
                                  size: 12,
                                  color: slate400,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Location link: Not available',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    color: slate400,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),

                          // Footer: location | date
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(height: 1, color: Color(0xFFF1F5F9)),
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: InkWell(
                                  onTap:
                                      hasLocationLink
                                          ? () => _openLocationLink(
                                            context,
                                            effectiveLocationLink,
                                          )
                                          : null,
                                  child: Text(
                                    location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 12,
                                      color:
                                          hasLocationLink
                                              ? sky
                                              : AppColors.textSecondary,
                                      decoration:
                                          hasLocationLink
                                              ? TextDecoration.underline
                                              : null,
                                      decorationColor: sky,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 12,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                date,
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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

  Future<void> _openLocationLink(BuildContext context, String urlString) async {
    final cleanUrl = urlString.trim();
    if (cleanUrl.isEmpty) return;
    try {
      Uri uri = Uri.parse(cleanUrl);
      if (!uri.hasScheme) {
        uri = Uri.parse('https://$cleanUrl');
      }
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        final fallbackLaunched = await launchUrl(uri);
        if (!fallbackLaunched && context.mounted) {
          _copyToClipboard(context, cleanUrl, 'Location link');
        }
      }
    } catch (_) {
      if (context.mounted) {
        _copyToClipboard(context, cleanUrl, 'Location link');
      }
    }
  }

  Future<void> _callPhone(BuildContext context, String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) return;
    final uri = Uri.parse('tel:$clean');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!launched && context.mounted) {
          _copyToClipboard(context, phone, 'Phone number');
        }
      }
    } catch (_) {
      if (context.mounted) {
        _copyToClipboard(context, phone, 'Phone number');
      }
    }
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$label copied to clipboard'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}

/// Scalloped "+50 Points" badge for completed tasks from the Figma task card.
class _ScallopBadge extends StatelessWidget {
  final String label;
  const _ScallopBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ScallopPainter(),
      child: SizedBox(
        width: 50,
        height: 50,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7C3AED),
                height: 1.1,
              ),
            ),
            const Text(
              'Points',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF7C3AED),
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScallopPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const bumps = 12;
    const steps = 180;
    final center = size.center(Offset.zero);
    final outer = size.width / 2;
    final inner = outer * 0.9;

    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * 2 * math.pi;
      final r = inner + (outer - inner) * (0.5 + 0.5 * math.cos(bumps * t));
      final p = Offset(
        center.dx + r * math.cos(t),
        center.dy + r * math.sin(t),
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = const Color(0xFFF3EAFF));
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFE4D2FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

