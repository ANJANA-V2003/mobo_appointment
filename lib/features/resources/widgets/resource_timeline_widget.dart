//
// import 'package:flutter/material.dart';
// import 'package:mobo_appointment_project/features/resources/models/resource_time_line_model.dart';
//
// class ResourceTimelineWidget extends StatelessWidget {
//   final List<ResourceTimelineModel> timeline;
//
//   const ResourceTimelineWidget({
//     super.key,
//     required this.timeline,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: timeline.map((segment) {
//         final percentage = segment.totalCapacity == 0
//             ? 0.0
//             : (segment.bookedCapacity / segment.totalCapacity)
//             .clamp(0.0, 1.0);
//
//         return Padding(
//           padding: const EdgeInsets.only(bottom: 8),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     '${segment.start.hour.toString().padLeft(2, '0')}:'
//                         '${segment.start.minute.toString().padLeft(2, '0')} - '
//                         '${segment.end.hour.toString().padLeft(2, '0')}:'
//                         '${segment.end.minute.toString().padLeft(2, '0')}',
//                     style: const TextStyle(fontSize: 12),
//                   ),
//                   Text(
//                     '${segment.bookedCapacity}/${segment.totalCapacity} booked',
//                     style: const TextStyle(
//                       fontSize: 12,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 5),
//               ClipRRect(
//                 borderRadius: BorderRadius.circular(5),
//                 child: LinearProgressIndicator(
//                   value: percentage,
//                   minHeight: 7,
//                   backgroundColor: Colors.grey.shade200,
//                   color: percentage == 0
//                       ? const Color(0xFF00A63E)
//                       : const Color(0xFFF97316),
//                 ),
//               ),
//             ],
//           ),
//         );
//       }).toList(),
//     );
//   }
// }
//
