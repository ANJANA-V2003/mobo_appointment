import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
import 'package:timetide/timetide.dart';

class NonRepeatingSlotEditor extends StatefulWidget {
  final ValueChanged<List<UniqueSlotModel>> onChanged;
  final List<UniqueSlotModel> initialSlots;

  const NonRepeatingSlotEditor({
    super.key,
    required this.onChanged,
    this.initialSlots = const [],
  });

  @override
  State<NonRepeatingSlotEditor> createState() =>
      _NonRepeatingSlotEditorState();
}

class _NonRepeatingSlotEditorState
    extends State<NonRepeatingSlotEditor> {
  late final TideInMemoryDatasource _datasource;
  late final TideController _controller;

  final List<UniqueSlotModel> _slots = [];
  final Map<String, UniqueSlotModel> _eventSlots = {};

  @override
  void initState() {
    super.initState();

    // Load existing slots and preserve their Odoo IDs.
    final events = <TideEvent>[];

    for (final slot in widget.initialSlots) {
      final eventId = slot.id?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString();

      final existingSlot = UniqueSlotModel(
        id: slot.id,
        start: slot.start,
        end: slot.end,
      );

      _slots.add(existingSlot);
      _eventSlots[eventId] = existingSlot;

      events.add(
        TideEvent(
          id: eventId,
          subject: 'Available',
          startTime: slot.start,
          endTime: slot.end,
          color: const Color(0xFFC03355),
        ),
      );
    }

    _datasource = TideInMemoryDatasource(events: events);

    _controller = TideController(
      datasource: _datasource,
      initialView: TideView.day,
      initialDate: _slots.isNotEmpty
          ? _slots.first.start
          : DateTime.now(),
    );
  }

  void _notifyParent() {
    widget.onChanged(List.unmodifiable(_slots));
  }

  bool _isValidRange(
      DateTime start,
      DateTime end, {
        String? excludeId,
      }) {
    if (!end.isAfter(start)) return false;

    final overlaps = _eventSlots.entries.any((entry) {
      if (entry.key == excludeId) return false;

      final slot = entry.value;

      return start.isBefore(slot.end) &&
          end.isAfter(slot.start);
    });

    if (overlaps) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This slot overlaps another slot.'),
        ),
      );
    }

    return !overlaps;
  }

  void _addSlot(DateTime start) {
    final end = start.add(const Duration(hours: 1));

    if (!_isValidRange(start, end)) return;

    final id = DateTime.now()
        .microsecondsSinceEpoch
        .toString();

    // New slots have no Odoo ID yet.
    final slot = UniqueSlotModel(
      id: null,
      start: start,
      end: end,
    );

    _controller.addEvent(
      TideEvent(
        id: id,
        subject: 'Available',
        startTime: start,
        endTime: end,
        color: const Color(0xFFC03355),
      ),
    );

    _eventSlots[id] = slot;
    _slots.add(slot);

    _notifyParent();
  }

  void _removeSlot(String eventId) {
    final slot = _eventSlots[eventId];

    if (slot == null) return;

    // Remove from the Tide calendar.
    _controller.removeEvent(eventId);

    // Remove from our local slot collection.
    _eventSlots.remove(eventId);
    _slots.remove(slot);

    // Notify the parent with the remaining slots.
    _notifyParent();
  }

  bool _updateSlot(
      TideEvent event,
      DateTime start,
      DateTime end,
      ) {
    final oldSlot = _eventSlots[event.id];

    if (oldSlot == null) return false;

    if (!_isValidRange(
      start,
      end,
      excludeId: event.id,
    )) {
      return false;
    }

    final index = _slots.indexOf(oldSlot);

    if (index == -1) return false;

    // Preserve the original Odoo ID when editing a slot.
    final updatedSlot = UniqueSlotModel(
      id: oldSlot.id,
      start: start,
      end: end,
    );

    _controller.updateEvent(
      event.copyWith(
        startTime: start,
        endTime: end,
      ),
    );

    _eventSlots[event.id] = updatedSlot;
    _slots[index] = updatedSlot;

    _notifyParent();

    return true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(physics: AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 400,
            child: TideTheme(
              data: TideThemeData(
                todayHighlightColor: AppTheme.primaryColor
              ),
              child: TideWeekView(
                controller: _controller,
                startHour: 0,
                endHour: 24,
                allowDragAndDrop: true,
                allowResize: true,
                dragSnapInterval: const Duration(minutes: 15),
                onEmptySlotTap: _addSlot,
                onDragEnd: (details) {
                  _updateSlot(
                    details.event,
                    details.newStart,
                    details.newEnd,
                  );
                },
                onResizeEnd: (details) {
                  _updateSlot(
                    details.event,
                    details.newStart,
                    details.newEnd,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),

          Text(
            'Total slots: ${_slots.length}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          SizedBox(
            height: 120,
            child: ListView.builder(
              itemCount: _slots.length,
              itemBuilder: (context, index) {
                final slot = _slots[index];

                final eventId = _eventSlots.entries
                    .firstWhere(
                      (entry) => identical(entry.value, slot),
                )
                    .key;

                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${slot.start.day}/${slot.start.month}/${slot.start.year}',
                  ),
                  subtitle: Text(
                    '${TimeOfDay.fromDateTime(slot.start).format(context)}'
                        ' - '
                        '${TimeOfDay.fromDateTime(slot.end).format(context)}',
                  ),
                  trailing: IconButton(
                    onPressed: () => _removeSlot(eventId),
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
