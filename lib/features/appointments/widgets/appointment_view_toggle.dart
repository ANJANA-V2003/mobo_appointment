import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

class AppointmentViewToggle extends StatelessWidget {
  final bool isList;
  final ValueChanged<bool> onChanged;

  const AppointmentViewToggle({
    super.key,
    required this.isList,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<bool>(
      color: Colors.white,
      onSelected: onChanged,
      offset: const Offset(0, 35),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: true,
          child: Row(
            children: [
              Padding(
                padding: EdgeInsets.all(4.0),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedMenu01,
                  size: 16,
                  strokeWidth: 3,
                ),
              ),
              SizedBox(width: 10),
              Text('List'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: false,
          child: Row(
            children: [
              Padding(
                padding: EdgeInsets.all(3.0),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedCalendar03,
                  size: 16,
                ),
              ),
              SizedBox(width: 10),
              Text('Calendar'),
            ],
          ),
        ),
      ],
      child: Container(
        padding: EdgeInsets.all(5),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10),
          color: Colors.grey.shade200,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(1),
                    child: HugeIcon(
                      size: 16,
                      strokeWidth: 1.5,
                      icon: isList
                          ? HugeIcons.strokeRoundedMenu01
                          : HugeIcons.strokeRoundedCalendar03,
                    ),
                  ),
                  SizedBox(width: 4),
                  Text(isList ? "List" : "Calendar"),
                  SizedBox(width: 6),
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedChevronDown,
                    size: 14,
                    strokeWidth: 3,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
