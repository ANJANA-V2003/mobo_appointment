// import 'package:flutter/material.dart';
// import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
// import 'package:timetide/timetide.dart';
//
// class NonRepeatingSlotEditor extends StatefulWidget {
//   final ValueChanged<List<UniqueSlotModel>> onChanged;
//
//   const NonRepeatingSlotEditor({
//     super.key,
//     required this.onChanged,
//   });
//
//   @override
//   State<NonRepeatingSlotEditor> createState() =>
//       _NonRepeatingSlotEditorState();
// }
//
// class _NonRepeatingSlotEditorState
//     extends State<NonRepeatingSlotEditor> {
//   late final TideInMemoryDatasource _datasource;
//   late final TideController _controller;
//   final List<UniqueSlotModel> _slots = [];
//
//   @override
//   void initState() {
//     super.initState();
//
//     _datasource = TideInMemoryDatasource(
//       events: [],
//     );
//
//     _controller = TideController(
//       datasource: _datasource,
//       initialView: TideView.day,
//       initialDate: DateTime.now(),
//     );
//   }
//
//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }
//
//   Future<void> _addSlot() async {
//     final selectedDate = _controller.displayDate;
//
//     final date = DateTime(
//       selectedDate.year,
//       selectedDate.month,
//       selectedDate.day,
//     );
//
//     final start = await showTimePicker(
//       context: context,
//       initialTime: const TimeOfDay(
//         hour: 9,
//         minute: 0,
//       ),
//       helpText: 'Select start time',
//     );
//
//     if (!mounted || start == null) return;
//
//     final end = await showTimePicker(
//       context: context,
//       initialTime: const TimeOfDay(
//         hour: 10,
//         minute: 0,
//       ),
//       helpText: 'Select end time',
//     );
//
//     if (!mounted || end == null) return;
//
//     final startDateTime = DateTime(
//       date.year,
//       date.month,
//       date.day,
//       start.hour,
//       start.minute,
//     );
//
//     final endDateTime = DateTime(
//       date.year,
//       date.month,
//       date.day,
//       end.hour,
//       end.minute,
//     );
//
//     if (!endDateTime.isAfter(startDateTime)) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content: Text(
//             'End time must be after start time.',
//           ),
//         ),
//       );
//       return;
//     }
//
//     _controller.addEvent(
//       TideEvent(
//         id: DateTime.now()
//             .microsecondsSinceEpoch
//             .toString(),
//         subject: 'Available',
//         startTime: startDateTime,
//         endTime: endDateTime,
//         color: const Color(0xFFC03355),
//       ),
//     );
//     _slots.add(
//       UniqueSlotModel(
//         start: startDateTime,
//         end: endDateTime,
//       ),
//     );
//
//     widget.onChanged(List.unmodifiable(_slots));
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'Available slots',
//           style: Theme.of(context).textTheme.titleMedium,
//         ),
//         const SizedBox(height: 12),
//         SizedBox(
//           height: 450,
//           child: TideDayView(
//             controller: _controller,
//             startHour: 0,
//             endHour: 24,
//             allowDragAndDrop: true,
//             allowResize: true,
//             dragSnapInterval: const Duration(
//               minutes: 15,
//             ),
//           ),
//         ),
//         const SizedBox(height: 12),
//         OutlinedButton.icon(
//           onPressed: _addSlot,
//           icon: const Icon(Icons.add),
//           label: const Text('Add slot'),
//         ),
//       ],
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/appointment_type/models/unique_slot_model.dart';
import 'package:timetide/timetide.dart';

class NonRepeatingSlotEditor extends StatefulWidget {
  final ValueChanged<List<UniqueSlotModel>> onChanged;

  const NonRepeatingSlotEditor({
    super.key,
    required this.onChanged,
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

    _datasource = TideInMemoryDatasource(events: []);

    _controller = TideController(
      datasource: _datasource,
      initialView: TideView.day,
      initialDate: DateTime.now(),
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

    final slot = UniqueSlotModel(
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

    final updatedSlot = UniqueSlotModel(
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Text(
        //   'Available slots',
        //   style: Theme.of(context).textTheme.titleMedium,
        // ),
        // const SizedBox(height: 8),
        // const Text(
        //   'Tap an empty time to add a slot. '
        //       'Drag its edges to change the duration.',
        // ),
        // const SizedBox(height: 12),
        SizedBox(
          height: 450,
          child:

          TideWeekView(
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
          )        ),
        const SizedBox(height: 12),
        Text('Total slots: ${_slots.length}'),
      ],
    );
  }
}