import 'package:flutter/material.dart';
import 'package:infinite_calendar_view/infinite_calendar_view.dart';

class CalendarSlotEditor extends StatefulWidget {
  const CalendarSlotEditor({super.key});

  @override
  State<CalendarSlotEditor> createState() =>
      _CalendarSlotEditorState();
}

class _CalendarSlotEditorState extends State<CalendarSlotEditor> {
  final EventsController _controller = EventsController();
  final List<Event> _slots = [];

  void _saveSlot(SlotSelection slot) {
    final start = slot.startDateTime;
    final end = start.add(
      Duration(minutes: slot.durationInMinutes),
    );

    final overlaps = _slots.any(
          (event) =>
      start.isBefore(event.endTime!) &&
          end.isAfter(event.startTime),
    );

    if (overlaps) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This slot overlaps an existing slot.'),
        ),
      );
      return;
    }

    final event = Event(
      startTime: start,
      endTime: end,
      title: 'Available',
    );

    _slots.add(event);

    _controller.updateCalendarData((calendarData) {
      calendarData.addEvents([event]);
    });

    debugPrint('Saved slot: $start - $end');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return EventsPlanner(
      controller: _controller,
      daysShowed: 3,
      dayParam: DayParam(
        onSlotMinutesRound: 30,
        slotSelectionParam: SlotSelectionParam(
          enableTapSlotSelection: true,
          enableLongPressSlotSelection: true,
          canDragSlotSelectionAfterShow: true,
          enableSlotSelectionResize: true,
          onSlotSelectionTap: _saveSlot,
        ),
      ),
    );
  }
}