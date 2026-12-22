import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointment_type/widgets/appointment_section_title.dart';

class AppointmentPresetSelector extends StatelessWidget {
  final Map<String, dynamic> templates;
  final String? selectedKey;
  final bool isApplied;
  final bool isLoading;
  final bool isApplying;
  final ValueChanged<String> onSelected;
  final VoidCallback onApply;

  const AppointmentPresetSelector({
    super.key,
    required this.templates,
    required this.selectedKey,
    required this.isApplied,
    required this.isLoading,
    required this.isApplying,
    required this.onSelected,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (templates.isEmpty) {
      return const Text('No appointment presets available.');
    }

    final entries = templates.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppointmentSectionTitle(title: 'Choose a Preset'),
        const Text(
          'Start with a predefined appointment type.',
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: entries.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 3.4,
          ),
          itemBuilder: (context, index) {
            final template = Map<String, dynamic>.from(
              entries[index].value as Map,
            );

            final key =
                template['template_key']?.toString() ?? entries[index].key;

            return AppointmentPresetCard(
              title: template['title']?.toString() ?? key,
              isSelected: selectedKey == key,
              onTap: isApplied || isApplying ? null : () => onSelected(key),
            );
          },
        ),
        if (!isApplied) ...[
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: selectedKey != null && !isApplying ? onApply : null,
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: isApplying
                  ? const SizedBox(
                      height: 19,
                      width: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Use Selected Preset'),
            ),
          ),
        ],
      ],
    );
  }
}

class AppointmentPresetCard extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback? onTap;

  const AppointmentPresetCard({
    super.key,
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? AppTheme.primaryColor.withOpacity(0.07)
          : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppTheme.primaryColor : Colors.grey.shade400,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  Icons.check_circle,
                  color: AppTheme.primaryColor,
                  size: 18,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
