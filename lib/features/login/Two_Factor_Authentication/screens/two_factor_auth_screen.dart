import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
// import 'package:material_ui/material_ui.dart';
import 'package:flutter/material.dart';
import 'package:mobo_appointment_project/shared/widgets/form/app_text_field.dart';

class TwoFactorAuthScreen extends StatefulWidget {
  final Future<void> Function(String code) onVerify;
  final String serverUrl;
  const TwoFactorAuthScreen({super.key, required this.onVerify, required this.serverUrl});

  @override
  State<TwoFactorAuthScreen> createState() => _TwoFactorAuthScreenState();
}

class _TwoFactorAuthScreenState extends State<TwoFactorAuthScreen> {
  final TextEditingController _verificationCodeController =
      TextEditingController();

  bool _isVerifying = false;
  String? _validationMessage;

  Future<void> _verifyCode() async {
    final enteredCode = _verificationCodeController.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(enteredCode)) {
      setState(() {
        _validationMessage = 'Please enter a valid 6-digit code.';
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _validationMessage = null;
    });

    try {
      await widget.onVerify(enteredCode);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _validationMessage = 'Invalid authentication code. Please try again.';
        _verificationCodeController.clear();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _verificationCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/login/loginbg.png', fit: BoxFit.cover),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const HugeIcon(
                      icon: HugeIcons.strokeRoundedTwoFactorAccess,
                      color: Colors.white,
                      size: 48,
                    ),

                    const SizedBox(height: 24),

                    Text(
                      'Two-factor Authentication',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      'To login , enter below the six-digit authentication code '
                      'provided by your Authenticator app.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                        fontSize: 14,
                        height: 1.5,
                        color: Colors.white70,
                      ),
                    ),

                    // add the server url here

                    if (widget.serverUrl.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Server: ${widget.serverUrl}',
                        style: GoogleFonts.manrope(
                          fontSize: 12,
                          color: Colors.white60,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 32),

                    AppTextField(
                      controller: _verificationCodeController,
                      keyboardType: TextInputType.number,
                      hintText: 'Enter TOTP code',
                      prefixIcon: Padding(
                        padding: const EdgeInsets.all(14),
                        child: HugeIcon(icon: HugeIcons.strokeRoundedSmsCode,
                          size: 15,
                          color: Colors.grey[600],),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter the verification code';
                        }

                        if (!RegExp(r'^\d{6}$').hasMatch(value.trim())) {
                          return 'Please enter a valid 6-digit code';
                        }

                        return null;
                      },
                    ),

                    if (_validationMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _validationMessage!,
                        style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isVerifying ? null : _verifyCode,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.black,
                          disabledForegroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isVerifying
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Verifying',
                                    style: GoogleFonts.manrope(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  LoadingAnimationWidget.staggeredDotsWave(
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ],
                              )
                            : Text(
                                'Verify & Login',
                                style: GoogleFonts.manrope(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
