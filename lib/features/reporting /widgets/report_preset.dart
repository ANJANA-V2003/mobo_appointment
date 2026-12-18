
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

enum ReportPreset {
  appointmentType,
  staffComparison,
  noShowTrend,
}

class ReportPresetSelector extends StatelessWidget {
  final ReportPreset selectedPreset;
  final ValueChanged<ReportPreset> onChanged;

  const ReportPresetSelector({
    super.key,
    required this.selectedPreset,
    required this.onChanged,
  });

  static const List<_PresetItem> _presets = [
    _PresetItem(
      preset: ReportPreset.appointmentType,
      title: 'By Type',
      icon:HugeIcons.strokeRoundedLayer,
    ),
    _PresetItem(
      preset: ReportPreset.staffComparison,
      title: 'Staff',
      icon: HugeIcons.strokeRoundedUserGroup02,
    ),
    _PresetItem(
      preset: ReportPreset.noShowTrend,
      title: 'No-show Trend',
      icon: HugeIcons.strokeRoundedAnalyticsDown,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _presets.map((item) {
          final isSelected = selectedPreset == item.preset;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => onChanged(item.preset),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.black
                      : (isDark
                      ? const Color(0xFFC03355)
                      : Colors.white),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: isSelected
                        ? Colors.black
                        : (isDark
                        ? const Color(0xFFC03355)
                        : Colors.grey.shade300),
                  ),
                ),
                child: Row(
                  children: [
                    HugeIcon(
                     icon:  item.icon,
                      size: 17,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.black54),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white70 : Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PresetItem {
  final ReportPreset preset;
  final String title;
  final List<List> icon;

  const _PresetItem({
    required this.preset,
    required this.title,
    required this.icon,
  });
}

