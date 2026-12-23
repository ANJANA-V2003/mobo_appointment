import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/login/forgot_password/services/password_reset_service.dart';
import 'package:mobo_appointment_project/shared/widgets/form/app_text_field.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String serverUrl;
  final String database;

  const ResetPasswordScreen({
    super.key,
    required this.serverUrl,
    required this.database,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _showErrorIcon = false;
  bool _isLoading = false;

  // String? _successMessage;
  bool _isEmailSent = false;
  String? _errorMessage;

  bool _showResetWebView = false;
  String _resetEmail = '';
  int _requestId = 0;

  Future<void> _handleResetPassword() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _showErrorIcon = true;
      // _successMessage = null;
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _resetEmail = _emailController.text.trim();
      _isLoading = true;
      _showResetWebView = true;
      _requestId++;
    });
  }

  void _onResetSuccess() {
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _showResetWebView = false;
      _showErrorIcon = false;
      _errorMessage = null;
      _isEmailSent = true;
    });
  }

  void _onResetError(String message) {
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      _showResetWebView = false;
      _isEmailSent = false;
      _errorMessage = message;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Widget _buildEmailSentView() {
    return Column(
      mainAxisSize: MainAxisSize.min,

      children: [
        // Glass success container
        ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 30,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.15),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedCircleCheck,
                      color: Color(0xFF01CA4B),
                      size: 50,
                    ),

                    const SizedBox(height: 18),
                    Text(
                      'Email Sent !',
                      style: GoogleFonts.montserrat(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Password reset email sent successfully. '
                      'Please check your email for reset instructions.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        height: 1.6,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Button outside the glass container
        SizedBox(
          width: 150,
          height: 52,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Back to Login',
              style: GoogleFonts.manrope(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppTheme.primaryColor,
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.disabled,
        child: Stack(
          children: [
            // Same background as the login screen.
            Positioned.fill(
              child: Image.asset('assets/login/loginbg.png', fit: BoxFit.cover),
            ),

            SafeArea(
              child: Column(
                children: [
                  // Back button
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      icon: HugeIcon(
                        icon: HugeIconsStrokeRounded.chevronLeft,
                        color: Colors.white,
                      ),
                    ),
                  ),

                  // Reset password form
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 24,
                        ),
                        child: AnimatedSwitcher(
                          duration: Duration(milliseconds: 350),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              HugeIcon(
                                icon: HugeIcons.strokeRoundedLockPassword,
                                color: Colors.white,
                                size: 55,
                              ),

                              const SizedBox(height: 25),

                              Text(
                                'Reset Password',
                                style: TextStyle(
                                  fontFamily:
                                      GoogleFonts.montserrat().fontFamily,
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 10),

                              Text(
                                "Enter your email address and we'll send you a "
                                'link to reset your password.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily:
                                      GoogleFonts.montserrat().fontFamily,
                                  color: const Color(0xbffafafa),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),

                              const SizedBox(height: 30),

                              Text(
                                "Server: ${widget.serverUrl}",
                                style: TextStyle(
                                  fontFamily:
                                      GoogleFonts.montserrat().fontFamily,
                                  color: const Color(0xbffafafa),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),

                              const SizedBox(height: 45),

                              // Email field
                              _isEmailSent
                                  ? _buildEmailSentView()
                                  : Column(
                                      children: [
                                        AppTextField(
                                          controller: _emailController,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          hintText: 'Email Address',
                                          onChanged: (value) {
                                            setState(() {
                                              // _successMessage = null;
                                              _errorMessage = null;
                                            });
                                          },

                                          // changes here
                                          validator: (value) {
                                            final email = value?.trim() ?? '';

                                            if (email.isEmpty) {
                                              return 'Email is required';
                                            }

                                            final emailPattern = RegExp(
                                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                                            );

                                            if (!emailPattern.hasMatch(email)) {
                                              return 'Enter a valid email address';
                                            }

                                            return null;
                                          },
                                          prefixIcon: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: HugeIcon(
                                              icon:
                                                  HugeIcons.strokeRoundedMail01,
                                              size: 15,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                          suffixIcon:
                                              _showErrorIcon &&
                                                  _emailController.text
                                                      .trim()
                                                      .isEmpty
                                              ? Padding(
                                                  padding: const EdgeInsets.all(
                                                    13,
                                                  ),
                                                  child: HugeIcon(
                                                    icon: HugeIconsStrokeRounded
                                                        .alertCircle,
                                                    color: Colors.red,
                                                    size: 20,
                                                  ),
                                                )
                                              : null,
                                        ),

                                        const SizedBox(height: 35),

                                        if (_errorMessage != null)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 16,
                                              right: 54,
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                HugeIcon(
                                                  icon: HugeIconsStrokeRounded
                                                      .alertCircle,
                                                  color: Colors.white,
                                                  size: 18,
                                                ),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    _errorMessage!,
                                                    textAlign: TextAlign.center,
                                                    style:
                                                        GoogleFonts.montserrat(
                                                          color: Colors.white,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),

                                        // Send reset email button
                                        SizedBox(
                                          width: double.infinity,
                                          height: 50,
                                          child: ElevatedButton(
                                            onPressed: _isLoading
                                                ? null
                                                : _handleResetPassword,
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.black,
                                              disabledBackgroundColor:
                                                  Colors.black,
                                              disabledForegroundColor:
                                                  Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                            child: _isLoading
                                                ? Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        children: [
                                                          Text(
                                                            "Sending ",
                                                            style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              fontSize: 14,
                                                              fontFamily:
                                                                  GoogleFonts.manrope()
                                                                      .fontFamily,
                                                            ),
                                                          ),

                                                          LoadingAnimationWidget.staggeredDotsWave(
                                                            color: Colors.white,
                                                            size: 15,
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  )
                                                : Text(
                                                    'Send',
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 14,
                                                      fontFamily:
                                                          GoogleFonts.manrope()
                                                              .fontFamily,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ),

                              // Error message
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (_showResetWebView)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 0,
                    child: PasswordResetService(
                      key: ValueKey(_requestId),
                      serverUrl: widget.serverUrl,
                      email: _resetEmail,
                      onSuccess: _onResetSuccess,
                      onError: _onResetError,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
