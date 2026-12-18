
import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';

class EditBookingStatusField extends StatefulWidget {
  final String selectedStatus;
  final ValueChanged<String> onChanged;

  const EditBookingStatusField({
    super.key,
    required this.selectedStatus,
    required this.onChanged,
  });

  @override
  State<EditBookingStatusField> createState() =>
      _EditBookingStatusFieldState();
}

class _EditBookingStatusFieldState extends State<EditBookingStatusField> {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _fieldKey = GlobalKey();

  OverlayEntry? _overlay;

  final List<Map<String, String>> _statuses = [
    {'value': 'request', 'label': 'Request'},
    {'value': 'booked', 'label': 'Booked'},
    {'value': 'attended', 'label': 'Checked-In'},
    {'value': 'no_show', 'label': 'No Show'},
    {'value': 'cancelled', 'label': 'Cancelled'},
  ];

  void _showDropdown() {
    if (_overlay != null) {
      _removeOverlay();
      return;
    }

    final renderBox =
    _fieldKey.currentContext!.findRenderObject() as RenderBox;

    final fieldSize = renderBox.size;

    _overlay = OverlayEntry(
      builder: (context) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _removeOverlay,
                child: Container(color: Colors.transparent),
              ),
            ),
            Positioned(
              width: fieldSize.width,
              child: CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                offset: Offset(0, fieldSize.height + 5),
                child: Material(
                  color: Colors.white,
                  elevation: 8,
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 220,
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: _statuses.length,
                      itemBuilder: (context, index) {
                        final status = _statuses[index];
                        // final isSelected =
                        //     widget.selectedStatus == status['value'];

                        return ListTile(
                          dense: true,
                          title: Text(status['label']!,style: TextStyle(fontSize: 13),),
                          // trailing: isSelected
                          //     ? const Icon(
                          //   Icons.check_circle,
                          //   color: AppTheme.primaryColor,
                          // )
                          //     : null,
                          onTap: () {
                            widget.onChanged(status['value']!);
                            _removeOverlay();
                          },
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    Overlay.of(context).insert(_overlay!);
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = _statuses.firstWhere(
          (item) => item['value'] == widget.selectedStatus,
      orElse: () => _statuses[1],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 8),
          CompositedTransformTarget(
            link: _layerLink,
            child: InkWell(
              key: _fieldKey,
              onTap: _showDropdown,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selected['label']!,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_down),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
