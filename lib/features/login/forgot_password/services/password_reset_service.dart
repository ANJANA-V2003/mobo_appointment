import 'dart:convert';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PasswordResetService extends StatefulWidget {
  final String serverUrl;
  final String email;
  final VoidCallback onSuccess;
  final ValueChanged<String> onError;

  const PasswordResetService({
    super.key,
    required this.serverUrl,
    required this.email,
    required this.onSuccess,
    required this.onError,
  });

  @override
  State<PasswordResetService> createState() => _PasswordResetServiceState();
}

class _PasswordResetServiceState extends State<PasswordResetService> {
  late final WebViewController _controller;

  bool _submitted = false;
  bool _finished = false;
  Timer? _timeout;
  Timer? _responseCheckTimer;
  int _responseCheckAttempts = 0;
  bool _isCheckingResponse = false;

  @override
  void initState() {
    super.initState();
    _timeout = Timer(
      const Duration(seconds: 60),
      () => _fail('The request timed out. Please try again.'),
    );
    _initializeWebView();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _responseCheckTimer?.cancel();
    super.dispose();
  }

  // bool _isCheckingResponse = false;

  void _startResponsePolling() {
    _responseCheckAttempts = 0;
    _responseCheckTimer?.cancel();

    _responseCheckTimer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) async {
        if (_finished || !mounted) {
          timer.cancel();
          return;
        }

        _responseCheckAttempts++;

        if (_responseCheckAttempts >= 55) {
          timer.cancel();
          return;
        }

        await _checkOdooResponse();
      },
    );
  }

  Future<void> _checkOdooResponse() async {
    if (_finished || !mounted || _isCheckingResponse) return;

    _isCheckingResponse = true;

    try {
      final result = await _controller.runJavaScriptReturningResult('''
      JSON.stringify({
        url: window.location.href,
        title: document.title,
        body: document.body ? document.body.innerText : '',
        error: document.querySelector(
          '.alert-danger, .alert-warning, .o_notification'
        )?.innerText || ''
      });
    ''');

      // WebView may return JSON as an encoded string.
      String jsonString = result.toString();

      try {
        final decoded = jsonDecode(jsonString);
        if (decoded is String) {
          jsonString = decoded;
        }
      } catch (_) {}

      final data = jsonDecode(jsonString) as Map<String, dynamic>;

      final body = (data['body'] ?? '').toString();
      final error = (data['error'] ?? '').toString().trim();

      final bodyLower = body.toLowerCase();
      final errorLower = error.toLowerCase();

      debugPrint('========== CHECKING ODOO RESPONSE ==========');
      debugPrint('ODOO BODY: $body');
      debugPrint('ODOO ERROR: $error');

      if (_finished || !mounted) return;

      // Existing account: Odoo confirms the reset request.
      if (bodyLower.contains(
        'password reset instructions sent to your email address',
      )) {
        _finished = true;
        _timeout?.cancel();
        _responseCheckTimer?.cancel();

        debugPrint('========== RESET REQUEST SUCCESS ==========');
        widget.onSuccess();
        return;
      }

      // Unknown email: inspect both the alert and page body.
      if (bodyLower.contains('no user found with this email address') ||
          errorLower.contains('no user found with this email address')) {
        _finished = true;
        _timeout?.cancel();
        _responseCheckTimer?.cancel();

        widget.onError('No user found with this email address.');
        return;
      }

      // Other explicit Odoo errors.
      if (error.isNotEmpty) {
        _finished = true;
        _timeout?.cancel();
        _responseCheckTimer?.cancel();

        final errorLower = error.toLowerCase();

        if (errorLower.contains('no account found for this login') ||
            errorLower.contains('no user found with this email address')) {
          widget.onError('No user found with this email address.');
        } else {
          widget.onError(error);
        }

        return;
      }

      debugPrint('No final response detected yet.');
    } catch (e) {
      debugPrint('ODOO RESPONSE CHECK ERROR: $e');
    } finally {
      _isCheckingResponse = false;
    }
  }

  void _initializeWebView() {
    final baseUrl = widget.serverUrl.replaceAll(RegExp(r'/+$'), '');

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) async {
            debugPrint('========== ODOO PAGE LOADED ==========');
            debugPrint('URL: $url');

            final pageInfo = await _controller.runJavaScriptReturningResult('''
        JSON.stringify({
          title: document.title,
          url: window.location.href,
          formCount: document.forms.length,
          loginField: !!document.querySelector(
            'input[name="login"]'
          ),
          body: document.body.innerText.substring(0, 500)
        });
      ''');

            debugPrint('PAGE INFO: $pageInfo');

            await _handlePageFinished(url);

            debugPrint('========== PAGE HANDLER COMPLETED ==========');
          },
          onWebResourceError: (error) {
            debugPrint('WebView error code: ${error.errorCode}');
            debugPrint('WebView error type: ${error.errorType}');
            debugPrint('WebView description: ${error.description}');
            debugPrint('Main frame: ${error.isForMainFrame}');

            if (error.isForMainFrame == true) {
              _fail(
                'Unable to connect to Odoo. '
                'Check your network connection and try again.',
              );
            }
          },
        ),
      )
      ..loadRequest(Uri.parse('$baseUrl/web/reset_password'));
  }

  Future<void> _handlePageFinished(String url) async {
    if (_finished || !mounted) return;

    try {
      if (!_submitted) {
        debugPrint('========== CHECKING RESET FORM ==========');

        final formFound = await _controller.runJavaScriptReturningResult('''
        (function() {
          const input = document.querySelector(
            'form input[name="login"]'
          );
          return input && input.form ? 'FOUND' : 'MISSING';
        })();
      ''');

        final formStatus = formFound.toString().replaceAll('"', '');

        debugPrint('FORM STATUS: $formStatus');

        if (formStatus != 'FOUND') {
          _fail('Odoo password reset form was not found.');
          return;
        }

        final email = jsonEncode(widget.email.trim());

        // Prevent another submission during navigation.
        _submitted = true;

        debugPrint('========== SENDING RESET REQUEST ==========');

        await _controller.runJavaScript('''
        (function() {
          const input = document.querySelector(
            'form input[name="login"]'
          );

          if (!input || !input.form) {
            console.error('Reset form not found');
            return;
          }

          const form = input.form;

          input.value = $email;

          input.dispatchEvent(
            new Event('input', { bubbles: true })
          );

          input.dispatchEvent(
            new Event('change', { bubbles: true })
          );

          const button = form.querySelector(
            'button[type="submit"], input[type="submit"]'
          );

          if (button) {
            button.click();
          } else {
            form.requestSubmit();
          }
        })();
      ''');

        debugPrint('========== RESET SCRIPT SENT ==========');
        _startResponsePolling();
      }
      else {
        await _checkOdooResponse();
      }
    } catch (e, stackTrace) {
      debugPrint('RESET PASSWORD ERROR: $e');
      debugPrint('$stackTrace');

      _fail('Unable to process the password reset request.');
    }
  }

  void _fail(String message) {
    if (_finished || !mounted) return;

    _finished = true;
    _timeout?.cancel();
    _responseCheckTimer?.cancel();

    widget.onError(message);
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: _controller);
  }
}
