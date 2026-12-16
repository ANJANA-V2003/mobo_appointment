import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:lottie/lottie.dart';
import 'package:mobo_appointment_project/core/routing/app_routes.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/resources/providers/resource_provider.dart';
import 'package:mobo_appointment_project/shared/widgets/snack_bar/custom_snack_bar.dart';
import 'package:provider/provider.dart';

import 'package:mobo_appointment_project/features/login/provider/auth_provider.dart';

class ResourceAvailabilityScreen extends StatefulWidget {
  const ResourceAvailabilityScreen({super.key});

  @override
  State<ResourceAvailabilityScreen> createState() =>
      _ResourceAvailabilityScreenState();
}

class _ResourceAvailabilityScreenState
    extends State<ResourceAvailabilityScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final client = context.read<AuthProvider>().client;

      if (client != null) {
        context.read<ResourceProvider>().fetchResourceAvailability(
          client: client,
        );
      }
    });
  }

  Future<void> _refreshResources() async {
    final client = context.read<AuthProvider>().client;

    if (client != null) {
      await context.read<ResourceProvider>().fetchResourceAvailability(
        client: client,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshResources,
      child: Scaffold(
        appBar: AppBar(
          forceMaterialTransparency: true,
          title: Padding(
            padding: const EdgeInsets.only(left: 10.0),
            child: const Text(
              'Resources',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        body: Consumer<ResourceProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return Center(
                child: LoadingAnimationWidget.staggeredDotsWave(
                  color: Color(0xFFC03355),
                  size: 50,
                ),
              );
            }

            if (provider.resources.isEmpty) {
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
                        'No resources found',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 15),
                      Text(
                        'There are no resources to display.',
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
              itemCount: provider.resources.length,
              itemBuilder: (context, index) {
                final resource = provider.resources[index];
                final totalBookings = provider.bookings
                    .where((booking) => booking.resourceId == resource.id)
                    .length;

                return GestureDetector(
                  onTap: () {
                    if (!provider.assignedResourceIds.contains(resource.id)) {
                      CustomSnackbar.showError(
                        context,
                        '${resource.name} is not assigned to any appointment type.',
                      );
                      return;
                    }

                    context.pushNamed(
                      AppRoutes.resourceDetails,
                      extra: resource,
                    );
                  },
                  child: Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 16,
                            left: 16,
                            right: 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                resource.name,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: 3,
                                      bottom: 3,
                                    ),
                                    child: HugeIcon(
                                      size: 18,
                                      strokeWidth: 2,
                                      icon: HugeIcons.strokeRoundedUsers,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    'Capacity: ${resource.capacity} per hour',
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),

                              provider.resourceAppointmentTypes[resource.id] ==
                                      null
                                  ? Text("")
                                  : Column(crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 10),
                                      Text(
                                        'Available for',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey.shade600,
                                        ),

                                      ),
                                      const SizedBox(height: 6),

                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children:
                                        (provider.resourceAppointmentTypes[resource
                                            .id] ??
                                            [])
                                            .map(
                                              (name) => Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppTheme.primaryColor
                                                  .withValues(alpha: 0.1),
                                              borderRadius:
                                              BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              name,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.primaryColor,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        )
                                            .toList(),
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                  ),
                            ],
                          ),
                        ),

                        Divider(color: Colors.grey.shade200, thickness: 1.5),
                        Padding(
                          padding: const EdgeInsets.only(
                            top: 4,
                            left: 16,
                            right: 16,
                            bottom: 16,
                          ),
                          child: Text(
                            "Today's Booking: $totalBookings",
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
