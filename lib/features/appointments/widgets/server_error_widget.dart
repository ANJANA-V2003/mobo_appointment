import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';

class ServerErrorWidget extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onRetry;
  final String title;
  final String message;

  const ServerErrorWidget({
    super.key,
    required this.isLoading,
    required this.onRetry,
    this.title = "Can't Reach Server",
    this.message =
    "Unable to connect to your Odoo server. Please check your network connection and try again.",
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.asset(
              'assets/lotties/Error 404.json',
              height: 280,
              width: 280,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 30),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: isLoading ? null : onRetry,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                side: BorderSide(color: AppTheme.primaryColor),
              ),
              child: const Text(
                "Retry",
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
