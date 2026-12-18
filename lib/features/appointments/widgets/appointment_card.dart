import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:share_plus/share_plus.dart';

class AppointmentCard extends StatelessWidget {
  final String clientName;
  final String appointmentTime;
  final String serviceName;
  final String? clientEmail;
  final String? status;
  final String? clientPhone;
  final List<List<dynamic>> serviceIcon;
  final Color? serviceIconColor;
  final VoidCallback? onTap;
  final VoidCallback? onSelectionToggle;
  final bool isLoading;
  final String? meetingLink;

  final bool isSelected;
  final bool isSelectionMode;

  const AppointmentCard({
    super.key,
    required this.clientName,
    required this.appointmentTime,
    required this.serviceName,
    this.serviceIcon = HugeIcons.strokeRoundedCalendar04,
    this.serviceIconColor,
    this.onTap,
    this.onSelectionToggle,
    this.isLoading = false,
    this.clientEmail,
    this.clientPhone,
    this.status,
    this.meetingLink,
    this.isSelected = false,
    this.isSelectionMode = false,
  });

  static const Color primaryColor = Color(0xFFC03355);

  Future<void> _shareAppointment() async {
    final details = StringBuffer();

    details.writeln('Appointment Details');
    details.writeln('Client: $clientName');
    details.writeln('Service: $serviceName');
    details.writeln('Time: $appointmentTime');

    if (status != null && status!.isNotEmpty) {
      details.writeln('Status: $status');
    }

    if (meetingLink != null && meetingLink!.isNotEmpty) {
      details.writeln('Meeting Link: $meetingLink');
    }

    await SharePlus.instance.share(
      ShareParams(text: details.toString(), subject: 'Appointment Details'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardColor = isSelected
        ? const Color(0xFFFFF6F8)
        : (isDark ? Colors.grey.shade900 : Colors.white);

    final borderColor = isSelected
        ? primaryColor
        : (isDark ? Colors.grey.shade700 : Colors.grey.shade300);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      child: GestureDetector(
        onTap: () {
          if (isSelectionMode) {
            onSelectionToggle?.call();
          } else {
            onTap?.call();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Client name, checkbox and appointment time
                Row(
                  children: [
                    if (isSelectionMode) ...[
                      GestureDetector(
                        onTap: onSelectionToggle,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          height: 20,
                          width: 20,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? primaryColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: isSelected
                                  ? primaryColor
                                  : Colors.grey.shade400,
                              width: 1,
                            ),
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check,
                                  size: 14,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],

                    Expanded(
                      child: Text(
                        clientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark ? Colors.white : primaryColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    const Icon(
                      Icons.access_time_rounded,
                      size: 16,
                      color: Color(0xFF626775),
                    ),

                    const SizedBox(width: 6),

                    Text(
                      appointmentTime,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Email
                Row(
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedMail01,
                      color: Color(0xFFC1C1C5),
                      size: 18,
                      strokeWidth: 2,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        clientEmail ?? "null",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Phone
                Row(
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedPhoneCall,
                      color: Color(0xFFC1C1C5),
                      size: 18,
                      strokeWidth: 2,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        clientPhone ?? "null",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Service and status
                Row(
                  children: [
                    HugeIcon(
                      icon: serviceIcon,
                      color: serviceIconColor ?? const Color(0xFFC1C1C5),
                      size: 18,
                      strokeWidth: 2,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        serviceName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    if (status != null && status!.isNotEmpty)
                      Container(
                        height: 20,
                        constraints: const BoxConstraints(minWidth: 65),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAEFF3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            status!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: primaryColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                // Meeting link
                if (meetingLink != null &&
                    meetingLink!.isNotEmpty &&
                    meetingLink!.toLowerCase() != 'false') ...[
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const HugeIcon(
                        icon: HugeIcons.strokeRoundedVideo01,
                        color: Color(0xFFC1C1C5),
                        size: 20,
                        strokeWidth: 2,
                      ),
                      const SizedBox(width: 8),

                      Expanded(
                        child: Container(
                          height: 30,
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.grey.shade800
                                : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.centerLeft,
                          child: Center(
                            child: SelectableText(
                              meetingLink!,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 11,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 4),

                      IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: isLoading ? null : _shareAppointment,
                        icon: const HugeIcon(
                          icon: HugeIcons.strokeRoundedShare08,
                          color: AppTheme.primaryColor,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
