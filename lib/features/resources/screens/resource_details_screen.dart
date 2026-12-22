import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/features/appointments/create_appointments/screen/new_booking_screen.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_model.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_time_line_model.dart';
import 'package:mobo_appointment_project/features/resources/providers/resource_provider.dart';
import 'package:provider/provider.dart';

class ResourceDetailScreen extends StatefulWidget {
  final ResourceModel resource;

  const ResourceDetailScreen({super.key, required this.resource});

  @override
  State<ResourceDetailScreen> createState() => _ResourceDetailScreenState();
}

class _ResourceDetailScreenState extends State<ResourceDetailScreen> {
  Future<void> _refreshResource() async {
    final client = context.read<AuthProvider>().client;

    if (client != null) {
      await context.read<ResourceProvider>().fetchResourceAvailability(
        client: client,
      );
    }
  }

  void _handleSlotTap(ResourceTimelineModel segment) {
    final isFullyBooked =
        segment.bookedCapacity >= segment.totalCapacity;

    if (isFullyBooked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This resource is fully booked for this time slot.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => NewBookingScreen(
        initialResource: widget.resource,
        initialStart: segment.start,
        initialEnd: segment.end,
      ),
    ).then((result) {
      if (result == true) {
        _refreshResource();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        forceMaterialTransparency: true,
        title: Text(
          widget.resource.name,
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Consumer<ResourceProvider>(
        builder: (context, provider, child) {
          final timeline = provider.timelines[widget.resource.id] ?? [];

          if (timeline.isEmpty) {
            return const Center(child: Text('No availability data found'));
          }

          return RefreshIndicator(
            onRefresh: _refreshResource,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  "Today's Booking Slots",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 12),

                // We'll add the individual timeline slots here.
                ...timeline.map((segment) {
                  final isBooked = segment.bookedCapacity > 0;
                  final isFullyBooked =
                      segment.bookedCapacity >= segment.totalCapacity;

                  return GestureDetector(
                    onTap:() =>  _handleSlotTap(segment),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${TimeOfDay.fromDateTime(segment.start).format(context)}'
                                ' - '
                                '${TimeOfDay.fromDateTime(segment.end).format(context)}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isFullyBooked
                                    ? 'Fully Booked'
                                    : isBooked
                                    ? 'Partially Booked'
                                    : 'Available',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isBooked
                                      ? Colors.grey
                                      : Color(0xffC03355),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${segment.bookedCapacity}/${segment.totalCapacity}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ],
            ),
          );
        },
      ),
    );
  }
}
