import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_section_title.dart';

class AppointmentMemberSelector extends StatelessWidget {
  final String title;
  final String description;
  final String emptyMessage;
  final List<Map<String, dynamic>> items;
  final List<int> selectedIds;
  final bool isLoading;
  final void Function(int id, bool selected) onChanged;

  const AppointmentMemberSelector({
    super.key,
    required this.title,
    required this.description,
    required this.emptyMessage,
    required this.items,
    required this.selectedIds,
    required this.isLoading,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppointmentSectionTitle(title: title),
        Text(
          description,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Text(
            emptyMessage,
            style: const TextStyle(color: Colors.grey),
          )
        else
          ...items.map((item) {
            final id = item['id'] as int;
            final name = item['name']?.toString() ?? '';

            return CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeColor: AppTheme.primaryColor,
              title: Text(name),
              value: selectedIds.contains(id),
              onChanged: (selected) {
                onChanged(id, selected ?? false);
              },
            );
          }),
      ],
    );
  }
}
