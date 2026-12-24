import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:mobo_appointment_project/core/theme/app_theme.dart';
import 'package:mobo_appointment_project/features/login/Two_Factor_Authentication/screens/two_factor_auth_screen.dart';
import 'package:mobo_appointment_project/features/login/services/totp_auth_service.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TotpAuthFlow extends StatefulWidget {
  final String serverUrl;
  final String username;
  final String password;
  final String database;
  final Future<void> Function(String sessionId) onAuthenticated;
  final ValueChanged<String> onError;

  const TotpAuthFlow({
    super.key,
    required this.serverUrl,
    required this.username,
    required this.password,
    required this.onAuthenticated,
    required this.onError,
    required this.database,
  });

  @override
  State<TotpAuthFlow> createState() => _TotpAuthFlowState();
}

class _TotpAuthFlowState extends State<TotpAuthFlow> {
  late final WebViewController _controller;
  late final TotpAuthService _totpService;

  static const MethodChannel _cookieChannel =
  MethodChannel('com.mobo.app/cookie_manager');

  Future<void> _clearOldCookies() async {
    try {
      final success = await _cookieChannel.invokeMethod<bool>(
        'clearCookies',
      );

      debugPrint('OLD WEBVIEW COOKIES CLEARED: $success');
    } catch (e) {
      debugPrint('COOKIE CLEAR ERROR: $e');
      rethrow;
    }
  }

  bool _showTwoFactor = false;
  bool _loginStarted = false;
  bool _authenticationFinished = false;
  bool _errorReported = false;

  @override
  void initState() {
    super.initState();

    _totpService = TotpAuthService(serverUrl: widget.serverUrl);

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            debugPrint('2FA PAGE STARTED: $url');
          },
          onPageFinished: (url) {
            debugPrint('2FA WEBVIEW URL: $url');
            _onPageFinished(url);
          },
          onWebResourceError: (error) {
            debugPrint('2FA WEB RESOURCE ERROR: ${error.description}');
          },
          onUrlChange: (change) {
            debugPrint('2FA URL CHANGE: ${change.url}');
          },
        ),
      );

    _totpService.attachController(_controller);

    _initializeWebView();
  }

  Future<void> _initializeWebView() async {
    try {
      // Clear any previous WebView login session.
      await _clearOldCookies();

      if (!mounted) return;

      // Load Odoo login page only after clearing cookies.
      await _controller.loadRequest(
        Uri.parse(
          '${widget.serverUrl}/web/login?db=${Uri.encodeQueryComponent(widget.database)}',
        ),
      );
    } catch (e) {
      debugPrint('WEBVIEW INITIALIZATION ERROR: $e');
      _reportError(e);
    }
  }

  Future<void> _onPageFinished(String url) async {
    if (!mounted || _authenticationFinished) return;

    debugPrint('================================');
    debugPrint('PAGE FINISHED: $url');
    debugPrint('LOGIN STARTED: $_loginStarted');
    debugPrint('SHOW 2FA: $_showTwoFactor');
    debugPrint('================================');

    try {
      await _totpService.handlePageFinished(url);

      if (!mounted || _authenticationFinished) return;

      if (url.contains('/web/login/totp')) { // to detect the 2FA
        debugPrint('TOTP PAGE DETECTED');

        if (!_showTwoFactor) {
          setState(() {
            _showTwoFactor = true;
          });
        }
        return;
      }

      if (url.contains('/web/login') && !_loginStarted) { // for normal login
        debugPrint('STARTING ODOO LOGIN');

        _loginStarted = true;
        await _startAuthentication();
      }
    } catch (e) {
      debugPrint('PAGE FINISHED ERROR: $e');
      _reportError(e);
    }
  }

  Future<void> _startAuthentication() async {
    try {
      debugPrint('SUBMITTING ODOO CREDENTIALS');

      final sessionId = await _totpService.login(
        username: widget.username,
        password: widget.password,
      );

      debugPrint('SESSION RECEIVED: ${sessionId.isNotEmpty}');

      if (!mounted || _authenticationFinished) return;

      _authenticationFinished = true;

      await widget.onAuthenticated(sessionId);
    } catch (e) {
      debugPrint('AUTHENTICATION ERROR: $e');

      _authenticationFinished = false;
      _reportError(e);
    }
  }

  Future<void> _verifyTotp(String code) async {
    await _totpService.submitTotp(code);
  }

  void _reportError(Object error) {
    if (_errorReported || !mounted) return;

    _errorReported = true;
    widget.onError(error.toString());
  }

  @override
  void dispose() {
    _totpService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0,
                child: WebViewWidget(controller: _controller),
              ),
            ),
          ),

          if (_showTwoFactor)
            TwoFactorAuthScreen(onVerify: _verifyTotp, serverUrl: widget.serverUrl,)
          else
            Stack(
              fit: StackFit.expand,
              children: [
                Container(color: Colors.white.withOpacity(0.35)),
                Center(
                  child: LoadingAnimationWidget.fourRotatingDots(
                    color: AppTheme.primaryColor,
                    size: 80,
                  ),
                ),
              ],
            ),
        ],
      ),
      // ),
    );
  }
}
