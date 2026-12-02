import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../models/appointment_filter_model.dart';

class AppointmentFilterSheet extends StatefulWidget {
  final AppointmentFilterModel initialFilters;

  final List<AppointmentFilterOption> types;
  final List<AppointmentFilterOption> staff;
  final List<AppointmentFilterOption> resources;

  // final ValueChanged<AppointmentFilterModel> onApply;

  final String initialStaffFilter;
  final Function(AppointmentFilterModel, String) onApply;

  const AppointmentFilterSheet({
    super.key,
    required this.initialFilters,
    required this.initialStaffFilter,
    required this.onApply,
    this.types = const [],
    this.staff = const [],
    this.resources = const [],
  });

  static const Color primaryColor = Color(0xFFC03355);

  @override
  State<AppointmentFilterSheet> createState() => _AppointmentFilterSheetState();
}

class _AppointmentFilterSheetState extends State<AppointmentFilterSheet> {
  late AppointmentFilterModel _filters;
  late String _staffFilter;
  bool _showGroupBy = false;

  final List<Map<String, String>> statuses = [
    {'label': 'Request', 'value': 'request'},
    {'label': 'Booked', 'value': 'booked'},
    {'label': 'Checked-In', 'value': 'attended'},
    {'label': 'No Show', 'value': 'no_show'},
    {'label': 'Cancelled', 'value': 'cancelled'},
  ];

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
    _staffFilter = widget.initialStaffFilter;
  }

  void _toggleStatus(String status) {
    final updated = Set<String>.from(_filters.statuses);

    if (updated.contains(status)) {
      updated.remove(status);
    } else {
      updated.add(status);
    }

    setState(() {
      _filters = _filters.copyWith(statuses: updated);
    });
    debugPrint('Updated status selection: $updated');
  }

  void _toggleOption({
    required int id,
    required Set<int> selected,
    required ValueChanged<Set<int>> onChanged,
  }) {
    final updated = Set<int>.from(selected);

    if (updated.contains(id)) {
      updated.remove(id);
    } else {
      updated.add(id);
    }

    onChanged(updated);
  }

  Widget _buildStaffScopeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Staff'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          children: [
            _buildChoiceChip(
              label: 'My Own',
              selected: _staffFilter == 'mine',
              onTap: () {
                setState(() {
                  _staffFilter = 'mine';
                });
              },
            ),
            _buildChoiceChip(
              label: 'All Staff',
              selected: _staffFilter == 'all',
              onTap: () {
                setState(() {
                  _staffFilter = 'all';
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _selectDate({required bool isStart}) async {
    final initialDate = isStart
        ? _filters.startDate ?? DateTime.now()
        : _filters.endDate ?? _filters.startDate ?? DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData(
            useMaterial3: true,
            colorScheme: const ColorScheme.light(
              primary: AppointmentFilterSheet
                  .primaryColor, // Selected date circle & OK/Cancel buttons
              onPrimary: Colors.white, // Text inside selected date circle
              surface: Colors.white, // Dialog background
              onSurface: Colors.black87, // Regular date numbers & header text
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white, // Dialog background color
              headerBackgroundColor:
                  AppointmentFilterSheet.primaryColor, // Top header area
              headerForegroundColor: Colors.white, // Top header text & icons
              todayBorder: const BorderSide(
                color: AppointmentFilterSheet.primaryColor,
              ),
              dividerColor: AppointmentFilterSheet.primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selectedDate == null) return;

    setState(() {
      if (isStart) {
        _filters = _filters.copyWith(
          startDate: selectedDate,
          clearEndDate:
              _filters.endDate != null &&
              _filters.endDate!.isBefore(selectedDate),
        );
      } else {
        _filters = _filters.copyWith(endDate: selectedDate);
      }
    });
  }

  void _clearAll() {
    setState(() {
      _filters = AppointmentFilterModel.empty();
      _staffFilter = 'mine';
    });

    widget.onApply(_filters, _staffFilter);
    Navigator.pop(context);
  }

  void _apply() {
    debugPrint('Applying filters: ${_filters.statuses}');
    widget.onApply(_filters, _staffFilter);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: MediaQuery.sizeOf(context).height * 0.68,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            _buildHandle(),
            _buildHeader(),
            _buildTabs(),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: _showGroupBy
                    ? _buildGroupByContent()
                    : _buildFilterContent(),
              ),
            ),

            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Container(
        width: 48,
        height: 5,
        decoration: BoxDecoration(
          color: const Color(0xFFCBD5E1),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Filter & Group By',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF191B35),
              ),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.close_rounded,
              color: Color(0xFF94A3B8),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F3F5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          _buildTab(
            label: 'Filter',
            selected: !_showGroupBy,
            onTap: () {
              setState(() => _showGroupBy = false);
            },
          ),
          _buildTab(
            label: 'Group By',
            selected: _showGroupBy,
            onTap: () {
              setState(() => _showGroupBy = true);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? AppointmentFilterSheet.primaryColor
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : const Color(0xFF475569),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStaffScopeSection(),
        const SizedBox(height: 28),

        // _buildSectionTitle('Status'),
        _buildSectionTitle('Status'),
        const SizedBox(height: 12),

        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: statuses.map((status) {
            final value = status['value']!;

            return _buildChoiceChip(
              label: status['label']!,
              selected: _filters.statuses.contains(value),
              onTap: () => _toggleStatus(value),
            );
          }).toList(),
        ),

        const SizedBox(height: 28),

        _buildSectionTitle('Date Range'),
        const SizedBox(height: 12),

        _buildDateField(
          label: _formatDate(_filters.startDate, 'Select start date'),
          onTap: () => _selectDate(isStart: true),
        ),

        const SizedBox(height: 12),

        _buildDateField(
          label: _formatDate(_filters.endDate, 'Select end date'),
          onTap: () => _selectDate(isStart: false),
        ),

        const SizedBox(height: 28),
      ],
    );
  }

  Widget _buildGroupByContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Group appointments by'),
        const SizedBox(height: 12),

        RadioGroup<AppointmentGroupBy>(
          groupValue: _filters.groupBy,
          onChanged: (value) {
            if (value == null) return;

            setState(() {
              _filters = _filters.copyWith(groupBy: value);
            });
          },
          child: Column(
            children: AppointmentGroupBy.values.map((group) {
              return Material(
                color: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      RadioListTile<AppointmentGroupBy>(
                        value: group,
                        title: Text(
                          group.label,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF334155),
                          ),
                        ),
                        subtitle: Text(
                          group.description,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF9E9E9E),
                          ),
                        ),
                        activeColor: AppointmentFilterSheet.primaryColor,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionSection({
    required String title,
    required List<AppointmentFilterOption> options,
    required Set<int> selectedIds,
    required ValueChanged<Set<int>> onChanged,
  }) {
    if (options.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(title),
          const SizedBox(height: 12),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: options.map((option) {
              return _buildChoiceChip(
                label: option.name,
                selected: selectedIds.contains(option.id),
                onTap: () {
                  _toggleOption(
                    id: option.id,
                    selected: selectedIds,
                    onChanged: onChanged,
                  );
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Color(0xFF252A41),
      ),
    );
  }

  Widget _buildChoiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppointmentFilterSheet.primaryColor
              : const Color(0xFFFAEFF3),
          border: Border.all(
            color: selected
                ? AppointmentFilterSheet.primaryColor
                : const Color(0xFFDCE3EF),
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF334155),
          ),
        ),
      ),
    );
  }

  Widget _buildDateField({required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFAEFF3),
          border: Border.all(color: const Color(0xFFDCE3EF)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedCalendar03,
              size: 18,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: label.startsWith('Select')
                    ? const Color(0xFF94A3B8)
                    : AppointmentFilterSheet.primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _clearAll,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 50),
                foregroundColor: AppointmentFilterSheet.primaryColor,
                side: const BorderSide(
                  color: AppointmentFilterSheet.primaryColor,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Clear All'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _apply,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 50),
                backgroundColor: AppointmentFilterSheet.primaryColor,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Apply'),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date, String placeholder) {
    if (date == null) return placeholder;

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }
}
