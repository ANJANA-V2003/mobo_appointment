import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:mobo_appointment_project/features/appointments/providers/appointment_booking_provider.dart';
import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/shared/widgets/form/app_text_field.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class AppointmentChatterScreen extends StatefulWidget {
  final int eventId;

  const AppointmentChatterScreen({super.key, required this.eventId});

  @override
  State<AppointmentChatterScreen> createState() =>
      _AppointmentChatterScreenState();
}

class _AppointmentChatterScreenState extends State<AppointmentChatterScreen> {
  final TextEditingController _messageController = TextEditingController();
  String _selectedComposerType = 'Message';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      final client = authProvider.client;

      if (client == null) return;

      context.read<AppointmentBookingProvider>().fetchChatterMessages(
        client: client,
        eventId: widget.eventId,
      );
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        forceMaterialTransparency: true,
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: HugeIcon(
            icon: HugeIcons.strokeRoundedChevronLeft,
            strokeWidth: 2,
          ),
        ),
        title: const Text(
          'Messages',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Choice chips
            Padding(
              padding: const EdgeInsets.only(left: 5, right: 5),
              child: Row(
                children: ['Message', 'Log note', 'Activity'].map((type) {
                  final isSelected = _selectedComposerType == type;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: SizedBox(
                          width: double.infinity,
                          child: Center(child: Text(type)),
                        ),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            _selectedComposerType = type;
                          });
                        },
                        selectedColor: Colors.black,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? Colors.white
                              : Colors.grey.shade700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isSelected
                                ? Colors.black
                                : Colors.grey.shade300,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Composer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
              child: AppTextField(
                color: Colors.white,
                controller: _messageController,
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedMessageMultiple01,
                    color: Colors.grey.shade400,
                  ),
                ),
                suffixIcon: Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedSent02,
                    color: Colors.grey.shade400,
                  ),
                ),
                hintText: _selectedComposerType == 'Activity'
                    ? 'Schedule an activity...'
                    : _selectedComposerType == 'Log note'
                    ? 'Write a log note...'
                    : 'Type your message here...',
              ),
            ),
            Expanded(
              child: Consumer<AppointmentBookingProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoadingChatter) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (provider.chatterErrorMessage != null) {
                    return Center(
                      child: Text(
                        'Could not load messages.\n${provider.chatterErrorMessage}',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  if (provider.chatterMessages.isEmpty) {
                    return const Center(child: Text('No messages found'));
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.only(left: 10, right: 10),
                    itemCount: provider.chatterMessages.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final message = provider.chatterMessages[index];

                      final authorRelation = message['author_id'];
                      final author =
                          authorRelation is List && authorRelation.length > 1
                          ? authorRelation[1].toString()
                          : 'Unknown';

                      final date = DateTime.tryParse(
                        (message['date'] ?? '').toString(),
                      );

                      final htmlBody = (message['body'] ?? '').toString();

                      // Check whether this is the first message of the day.
                      final showDate =
                          date != null &&
                          (index == 0 ||
                              DateTime.tryParse(
                                    (provider.chatterMessages[index -
                                                1]['date'] ??
                                            '')
                                        .toString(),
                                  )?.toLocal().year !=
                                  date.toLocal().year ||
                              DateTime.tryParse(
                                    (provider.chatterMessages[index -
                                                1]['date'] ??
                                            '')
                                        .toString(),
                                  )?.toLocal().month !=
                                  date.toLocal().month ||
                              DateTime.tryParse(
                                    (provider.chatterMessages[index -
                                                1]['date'] ??
                                            '')
                                        .toString(),
                                  )?.toLocal().day !=
                                  date.toLocal().day);

                      return Column(
                        children: [
                          // Date header
                          if (showDate)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    child: Container(
                                      height: 25,
                                      width: 100,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        color: Colors.grey.shade300,
                                      ),
                                      child: Center(
                                        child: Text(
                                          DateFormat(
                                            'MMM d, yyyy',
                                          ).format(date.toLocal()),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey.shade800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Message
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: _buildAuthorAvatar(
                                  message['author_image'] as String?,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Card(
                                  shadowColor: Colors.grey.shade50,
                                  color: Colors.white,
                                  margin: EdgeInsets.zero,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                author,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            if (date != null)
                                              Text(
                                                TimeOfDay.fromDateTime(
                                                  date.toLocal(),
                                                ).format(context),
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(
                                                      color:
                                                          Colors.grey.shade600,
                                                    ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        HtmlWidget(htmlBody),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthorAvatar(dynamic imageData) {
    if (imageData is String && imageData.isNotEmpty) {
      try {
        return CircleAvatar(
          radius: 20,
          backgroundColor: Colors.grey.shade200,
          backgroundImage: MemoryImage(base64Decode(imageData)),
        );
      } catch (e) {
        debugPrint('Avatar decoding error: $e');
      }
    }

    return CircleAvatar(
      radius: 18,
      backgroundColor: Colors.grey.shade200,
      child: const Icon(Icons.person, color: Colors.grey),
    );
  }
}
