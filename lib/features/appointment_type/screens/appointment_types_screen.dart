import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:lottie/lottie.dart';
import 'package:mobo_appointment_project/core/routing/app_routes.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/appointment_type/screens/edit_appointment_type_screen.dart';
import 'package:mobo_appointment_project/features/appointment_type/screens/new_appointment_type_screen.dart';
import 'package:mobo_appointment_project/features/appointment_type/services/appointment_type_service.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/server_error_widget.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:provider/provider.dart';

import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';
import 'package:mobo_appointment_project/features/appointment_type/providers/appointment_type_provider.dart';
import 'package:share_plus/share_plus.dart';

class AppointmentTypesScreen extends StatefulWidget {
  const AppointmentTypesScreen({super.key});

  @override
  State<AppointmentTypesScreen> createState() => _AppointmentTypesScreenState();
}

class _AppointmentTypesScreenState extends State<AppointmentTypesScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAppointmentTypes();
    });
  }

  Future<void> _loadAppointmentTypes() async {
    final authProvider = context.read<AuthProvider>();
    final client = authProvider.client;

    if (client == null) return;

    await context.read<AppointmentTypeProvider>().fetchAppointmentTypes(
      client: client,
    );
    // temporary inspect
    await context.read<AppointmentTypeProvider>().fetchAppointmentTemplates(
      client: client,
    );

    // await AppointmentTypeService().inspectUniqueSlots(client);
  }

  Future<void> _shareAppointmentType(
    int appointmentTypeId,
    String appointmentName,
  ) async {
    final authProvider = context.read<AuthProvider>();
    final client = authProvider.client;

    if (client == null) return;
    final result = await client.callKw({
      'model': 'ir.model',
      'method': 'search_read',
      'args': [
        [
          ['model', 'ilike', 'appointment'],
        ],
      ],
      'kwargs': {
        'fields': ['name', 'model'],
        'order': 'model',
      },
    });

    for (final item in result) {
      debugPrint('${item['model']} : ${item['name']}');
    }

    try {
      final invite = await AppointmentTypeService().getOrCreateInvite(
        client: client,
        appointmentTypeId: appointmentTypeId,
      );

      if (!mounted || invite == null) return;

      final bookingUrl = invite['book_url']?.toString() ?? '';

      if (bookingUrl.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking link not available')),
        );
        return;
      }

      await SharePlus.instance.share(
        ShareParams(
          text: 'Book your $appointmentName appointment here:\n$bookingUrl',
          subject: 'Book an Appointment',
        ),
      );
      debugPrint('Share URL: $bookingUrl');
    } catch (e) {
      if (!mounted) return;
      CustomSnackbar.showError(context, "Unable to generate booking link: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadAppointmentTypes,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => context.pop(),
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedChevronLeft,
              strokeWidth: 2,
            ),
          ),
          forceMaterialTransparency: true,
          title: const Text(
            'Appointment Types',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        body: Consumer<AppointmentTypeProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return Center(
                child: LoadingAnimationWidget.staggeredDotsWave(
                  color: Color(0xFFC03355),
                  size: 50,
                ),
              );
            }

            if (provider.error != null) {
              return Expanded(
                child: ServerErrorWidget(
                  isLoading: provider.isLoading,
                  onRetry: () async {
                    _loadAppointmentTypes();
                  },
                ),
              );
            }

            if (provider.appointmentTypes.isEmpty) {
              return SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Lottie.asset(
                        'assets/lotties/empty ghost.json',
                        height: 280,
                        width: 280,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 15),
                      Text(
                        'No appointment types found',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 15),
                      Text(
                        'There are no appointment types to display.',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.appointmentTypes.length,
              itemBuilder: (context, index) {
                final appointmentType = provider.appointmentTypes[index];

                final staffNames = appointmentType.staffIds
                    .map((id) => provider.staffNames[id])
                    .whereType<String>()
                    .where((name) => name.isNotEmpty)
                    .toList();

                return GestureDetector(
                  onTap: () async {
                    final result = await context.push<bool>(
                      '/appointment-type/details/${appointmentType.id}',
                    );

                    if (result == true && context.mounted) {
                      await context.read<AppointmentTypeProvider>().fetchAppointmentTypes(
                        client: context.read<AuthProvider>().client!,
                      );
                    }
                  },
                  child: Card(
                    color: Colors.white,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 12,
                            top: 12,
                            right: 12,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      appointmentType.name,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    height: 35,
                                    width: 35,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black12,
                                          blurRadius: 4,
                                        ),
                                      ],
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: IconButton(
                                      icon: HugeIcon(
                                        icon: HugeIcons.strokeRoundedPencilEdit02,
                                        size: 18,
                                        strokeWidth: 2,
                                      ),
                                      onPressed: () async {
                                        debugPrint('LIST: Opening edit screen');

                                        final result = await Navigator.push<bool>(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => EditAppointmentTypeScreen(
                                              appointmentTypeId: appointmentType.id,
                                            ),
                                          ),
                                        );
                                        debugPrint('LIST: Edit screen returned: $result');

                                        debugPrint('LIST: Returned result = $result');

                                        if (result == true && context.mounted) {
                                          await context.read<AppointmentTypeProvider>().fetchAppointmentTypes(
                                            client: context.read<AuthProvider>().client!,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Container(
                                    height: 35,
                                    width: 35,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black12,
                                          blurRadius: 4,
                                        ),
                                      ],
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: IconButton(
                                      icon: HugeIcon(
                                        icon: HugeIcons.strokeRoundedShare08,
                                        size: 18,
                                        strokeWidth: 2,
                                      ),
                                      onPressed: () {
                                        _shareAppointmentType(
                                          appointmentType.id,
                                          appointmentType.name,
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: appointmentType.isPublished
                                      ? AppTheme.primaryColor
                                      : Colors.grey.withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  appointmentType.isPublished
                                      ? 'Published'
                                      : 'Unpublished',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: appointmentType.isPublished
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(5.0),
                                    child: HugeIcon(
                                      color: Colors.grey,
                                      icon: HugeIcons.strokeRoundedTime04,
                                      size: 18,
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  Text(
                                    'Duration: ${appointmentType.duration == appointmentType.duration.toInt() ? '${appointmentType.duration.toInt()} hour${appointmentType.duration.toInt() == 1 ? '' : 's'}' : '${(appointmentType.duration * 60).toInt()} minutes'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(5.0),
                                    child: HugeIcon(
                                      color: Colors.grey,
                                      icon: HugeIcons.strokeRoundedUserGroup,
                                      size: 18,
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  Text(
                                    staffNames.isEmpty
                                        ? 'No staff assigned'
                                        : 'Staff: ${staffNames.join(', ')}',
                                    style: TextStyle(fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Divider(color: Colors.grey.shade300, thickness: 1.5),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 12,
                            right: 12,
                            top: 5,
                            bottom: 5,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Today's Bookings",
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: Colors.grey.shade500,
                                ),
                              ),

                              Container(
                                height: 30,
                                width: 30,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Center(
                                  child: Text(
                                    "${provider.todayBookingCounts[appointmentType.id] ?? 0}",
                                    style: TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: AppTheme.primaryColor,
          child: HugeIcon(
            icon: HugeIcons.strokeRoundedAdd01,
            color: Colors.white,
            strokeWidth: 2,
          ),

          onPressed: () async {
            debugPrint('LIST: Opening new appointment type');

            final result = await context.pushNamed<bool>(
              AppRoutes.newAppointmentType,
            );

            debugPrint('LIST: Create screen returned: $result');

            if (result == true && context.mounted) {
              await context.read<AppointmentTypeProvider>().fetchAppointmentTypes(
                client: context.read<AuthProvider>().client!,
              );
            }
          },
        ),
      ),
    );
  }
}
