import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';

enum ReportPeriod { thisMonth, lastMonth, custom }

class ReportFilter extends StatefulWidget {
  final DateTime startDate;
  final DateTime endDate;
  final ValueChanged<DateTimeRange> onDateRangeChanged;

  const ReportFilter({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.onDateRangeChanged,
  });

  @override
  State<ReportFilter> createState() => _ReportFilterState();
}

class _ReportFilterState extends State<ReportFilter> {
  late DateTime _startDate;
  late DateTime _endDate;
  ReportPeriod _selectedPeriod = ReportPeriod.thisMonth;

  @override
  void initState() {
    super.initState();
    _startDate = widget.startDate;
    _endDate = widget.endDate;
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  DateTimeRange _thisMonthRange() {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month, 1),
      end: DateTime(now.year, now.month, now.day),
    );
  }

  DateTimeRange _lastMonthRange() {
    final now = DateTime.now();
    return DateTimeRange(
      start: DateTime(now.year, now.month - 1, 1),
      end: DateTime(now.year, now.month, 0),
    );
  }

  Future<DateTime?> _selectDate({
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
    required String helpText,
  }) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: helpText,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
            datePickerTheme: DatePickerThemeData(
              dividerColor: AppTheme.primaryColor,
              headerBackgroundColor: AppTheme.primaryColor, // Header background
              headerForegroundColor: Colors.white, // "Select Start Date", "Tue, Dec 1", and pencil icon
              surfaceTintColor: Colors.transparent, // Keeps the bottom calendar area pure white
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
  }

  Future<DateTimeRange?> _selectCustomRange() async {
    final startDate = await _selectDate(
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Select Start Date',
    );

    if (startDate == null || !mounted) return null;

    final endDate = await _selectDate(
      initialDate: _endDate.isBefore(startDate) ? startDate : _endDate,
      firstDate: startDate,
      lastDate: DateTime(2035),
      helpText: 'Select End Date',
    );

    if (endDate == null || !mounted) return null;

    setState(() {
      _startDate = startDate;
      _endDate = endDate;
      _selectedPeriod = ReportPeriod.custom;
    });

    final range = DateTimeRange(start: startDate, end: endDate);
    widget.onDateRangeChanged(range);

    return range;
  }
  void _selectPeriod(ReportPeriod period) {
    if (period == ReportPeriod.custom) {
      _selectCustomRange();
      return;
    }

    final range = period == ReportPeriod.thisMonth
        ? _thisMonthRange()
        : _lastMonthRange();

    setState(() {
      _selectedPeriod = period;
      _startDate = range.start;
      _endDate = range.end;
    });

    widget.onDateRangeChanged(range);
  }

  Widget _buildChip(String label, ReportPeriod period) {
    final isSelected = _selectedPeriod == period;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => _selectPeriod(period),
      showCheckmark: false,
      selectedColor: isDark ? AppTheme.primaryColor : Colors.black,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected
            ? Colors.black
            : isDark
            ? AppTheme.primaryColor
            : Colors.grey.shade300,
      ),
      labelStyle: TextStyle(
        color: isSelected
            ? Colors.white
            : isDark
            ? Colors.white70
            : Colors.black87,
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            _buildChip('This Month', ReportPeriod.thisMonth),
            _buildChip('Last Month', ReportPeriod.lastMonth),
            _buildChip('Custom', ReportPeriod.custom),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
            ),
          ),
          child: Row(
            children: [
           HugeIcon(
              icon: HugeIcons.strokeRoundedCalendar03,
              color: Color(0xFFC03355),
              size: 20,
            ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selected Report Period',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white60 : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatDate(_startDate)} - ${_formatDate(_endDate)}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
