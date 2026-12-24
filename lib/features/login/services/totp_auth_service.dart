
import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TotpAuthService {
  TotpAuthService({required this.serverUrl});

  final String serverUrl;

  static const MethodChannel _cookieChannel = MethodChannel(
    'com.mobo.app/cookie_manager',
  );

  WebViewController? _controller;

  Completer<String>? _loginCompleter;
  Completer<void>? _totpCompleter;

  bool _waitingForTotp = false;
  bool _loginCompleted = false;
  bool _completingAuthentication = false;

  bool get waitingForTotp => _waitingForTotp;
  bool get loginCompleted => _loginCompleted;

  void attachController(WebViewController controller) {
    _controller = controller;
  }

  Future<String> login({
    required String username,
    required String password,
  }) async {
    if (_controller == null) {
      throw Exception('WebView controller is not initialized.');
    }

    if (_loginCompleter != null && !_loginCompleter!.isCompleted) {
      throw Exception('Authentication is already in progress.');
    }

    _loginCompleter = Completer<String>();
    _waitingForTotp = false;
    _loginCompleted = false;
    _completingAuthentication = false;

    try {
      final result = await _controller!.runJavaScriptReturningResult('''
  (function() {
    const loginField = document.querySelector('input[name="login"]');

    if (!loginField) return "LOGIN_FIELD_NOT_FOUND";

    const loginForm = loginField.closest('form');

    if (!loginForm) return "LOGIN_FORM_NOT_FOUND";

    const passwordField = loginForm.querySelector(
      'input[name="password"]'
    );

    if (!passwordField) return "PASSWORD_FIELD_NOT_FOUND";

    const submitButton = loginForm.querySelector(
      'button[type="submit"], input[type="submit"]'
    );

    loginField.value = ${jsonEncode(username)};
    passwordField.value = ${jsonEncode(password)};

    loginField.dispatchEvent(
      new Event('input', { bubbles: true })
    );

    passwordField.dispatchEvent(
      new Event('input', { bubbles: true })
    );

    window.__moboSubmitObserved = false;

    loginForm.addEventListener('submit', function() {
      window.__moboSubmitObserved = true;
    }, true);

    const isValid = loginForm.checkValidity();

    const fields = Array.from(loginForm.elements).map(function(field) {
      return {
        name: field.name,
        type: field.type,
        value: field.type === 'password'
          ? '[REDACTED]'
          : field.value
      };
    });

    if (!isValid) {
      return JSON.stringify({
        result: 'FORM_INVALID',
        invalidFields: Array.from(loginForm.elements)
          .filter(field => !field.checkValidity())
          .map(field => field.name),
        fields: fields
      });
    }

    if (!submitButton) {
  return "SUBMIT_BUTTON_NOT_FOUND";
}

submitButton.click();

return JSON.stringify({
  result: "BUTTON_CLICKED",
  submitButtonFound: true,
  submitEventObserved: window.__moboSubmitObserved
});

    return JSON.stringify({
      result: 'SUBMIT_CALLED',
      submitButtonFound: !!submitButton,
      submitEventObserved: window.__moboSubmitObserved,
      action: loginForm.action,
      method: loginForm.method,
      fields: fields
    });
  })();
''');

      debugPrint('LOGIN SUBMISSION DIAGNOSTICS: $result');

      await Future.delayed(const Duration(seconds: 2));

      final pageState = await _controller!.runJavaScriptReturningResult('''
  JSON.stringify({
    url: window.location.href,
    title: document.title,
    readyState: document.readyState,
    submitObserved: window.__moboSubmitObserved,
    errors: Array.from(
      document.querySelectorAll('.alert-danger, .o_login_error, .alert')
    ).map(el => el.innerText.trim()).filter(text => text.length > 0)
  });
''');

      debugPrint('PAGE STATE AFTER LOGIN: $pageState');

      debugPrint('LOGIN JAVASCRIPT RESULT: $result');

      final formState = await _controller!.runJavaScriptReturningResult('''
      JSON.stringify({
      url: window.location.href,
      loginValue: document.querySelector('input[name="login"]')?.value,
      passwordFieldExists: !!document.querySelector('input[name="password"]'),
      formAction: document.querySelector('input[name="login"]')?.closest('form')?.action,
      formMethod: document.querySelector('input[name="login"]')?.closest('form')?.method,
      errorMessages: Array.from(
      document.querySelectorAll('.alert-danger, .o_login_error')
      ).map(el => el.innerText.trim())
     });
     ''');

      debugPrint('LOGIN FORM STATE: $formState');
      //

      if (result.toString().contains('_NOT_FOUND')) {
        throw Exception('Odoo login form could not be located: $result');
      }

      if (result.toString().contains('LOGIN_FORM_NOT_FOUND')) {
        throw Exception('Odoo login form was not found.');
      }
    } catch (e) {
      _completeWithError(e.toString());
    }

    return _loginCompleter!.future.timeout(
      const Duration(minutes: 3),
      onTimeout: () {
        throw TimeoutException('Odoo authentication timed out.');
      },
    );
  }

  Future<void> submitTotp(String code) async {
    if (!_waitingForTotp) {
      throw Exception('Odoo is not waiting for a TOTP code.');
    }

    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      throw Exception('Enter a valid 6-digit verification code.');
    }

    if (_controller == null) {
      throw Exception('WebView controller is unavailable.');
    }

    if (_totpCompleter != null && !_totpCompleter!.isCompleted) {
      throw Exception('Verification is already in progress.');
    }

    final completer = Completer<void>();
    _totpCompleter = completer;

    try {
      final result = await _controller!.runJavaScriptReturningResult('''
      (function() {
        const codeField = document.querySelector(
          'input[name="totp_token"]'
        );

        if (!codeField) {
          return "TOTP_INPUT_NOT_FOUND";
        }

        const form = codeField.closest('form');

        if (!form) {
          return "TOTP_FORM_NOT_FOUND";
        }

        const submitButton = form.querySelector(
          'button[type="submit"]'
        );

        if (!submitButton || submitButton.disabled) {
          return "TOTP_SUBMIT_BUTTON_NOT_FOUND";
        }

        codeField.value = ${jsonEncode(code)};

        codeField.dispatchEvent(
          new Event('input', { bubbles: true })
        );

        codeField.dispatchEvent(
          new Event('change', { bubbles: true })
        );

        submitButton.click();

        return "TOTP_SUBMITTED";
      })();
    ''');

      debugPrint('TOTP SUBMISSION RESULT: $result');

      if (result.toString().contains('NOT_FOUND')) {
        throw Exception('Odoo verification form could not be submitted.');
      }

      await completer.future.timeout(
        const Duration(seconds: 45),
        onTimeout: () {
          throw TimeoutException(
            'Verification response timed out. Please try again.',
          );
        },
      );
    } finally {
      if (identical(_totpCompleter, completer)) {
        _totpCompleter = null;
      }
    }
  }

  Future<void> handlePageFinished(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;

    final path = uri.path;

    debugPrint('--------------------------------');
    debugPrint('2FA PAGE FINISHED: $url');
    debugPrint('PATH: $path');
    debugPrint('Waiting for TOTP: $_waitingForTotp');
    debugPrint('Login completed: $_loginCompleted');
    debugPrint('--------------------------------');

    if (_loginCompleted || _loginCompleter == null) return;

    // Odoo is requesting the TOTP verification code.
    if (path == '/web/login/totp') {
      debugPrint('2FA: TOTP PAGE DETECTED');

      _waitingForTotp = true;

      if (_totpCompleter != null && !_totpCompleter!.isCompleted) {
        debugPrint('2FA: OTP PAGE RELOADED AFTER SUBMISSION');

        _completeTotpWithError(
          'Odoo did not accept the verification code. Please try again.',
        );
      }

      return;
    }

    // Login page is still displayed.
    if (path == '/web/login') {
      debugPrint('2FA: STILL ON LOGIN PAGE');
      return;
    }

    // Odoo backend reached: this can happen with or without 2FA.
    if (path == '/odoo' || _waitingForTotp) {
      debugPrint('AUTHENTICATION: BACKEND PAGE DETECTED');
      debugPrint('AUTHENTICATION: CHECKING ODOO SESSION');

      await _completeAuthentication();
      return;
    }

    debugPrint('AUTHENTICATION: IGNORING UNRELATED PAGE');
  }

  Future<void> _completeAuthentication() async {
    if (_loginCompleted || _completingAuthentication) return;

    _completingAuthentication = true;

    try {
      String? cookies;

      for (int attempt = 0; attempt < 5; attempt++) {
        cookies = await _getNativeCookies();

        final sessionId = _extractSessionId(cookies);
        debugPrint(
          'SESSION COOKIE CHECK: ${sessionId != null && sessionId.isNotEmpty}',
        );

        if (sessionId != null && sessionId.isNotEmpty) {
          // await debugWebViewSession(); // changes

          _loginCompleted = true;
          _waitingForTotp = false;

          if (!_loginCompleter!.isCompleted) {
            _loginCompleter!.complete(sessionId);
          }

          if (_totpCompleter != null && !_totpCompleter!.isCompleted) {
            _totpCompleter!.complete();
          }

          return;
        }

        await Future.delayed(const Duration(milliseconds: 300));
      }

      throw Exception('Unable to retrieve Odoo session_id cookie.');
    } catch (e) {
      _completeWithError(e.toString());
      _completeTotpWithError(e.toString());
    } finally {
      _completingAuthentication = false;
    }
  }

  Future<String?> _getNativeCookies() async {
    return _cookieChannel.invokeMethod<String>('getCookies', {
      'url': serverUrl,
    });
  }

  String? _extractSessionId(String? cookieString) {
    if (cookieString == null || cookieString.isEmpty) {
      return null;
    }

    for (final cookie in cookieString.split(';')) {
      final separatorIndex = cookie.indexOf('=');

      if (separatorIndex == -1) continue;

      final name = cookie.substring(0, separatorIndex).trim();
      final value = cookie.substring(separatorIndex + 1).trim();

      if (name == 'session_id' && value.isNotEmpty) {
        return value;
      }
    }

    return null;
  }

  void _completeWithError(String message) {
    if (_loginCompleter != null && !_loginCompleter!.isCompleted) {
      _loginCompleter!.completeError(Exception(message));
    }
  }

  void _completeTotpWithError(String message) {
    if (_totpCompleter != null && !_totpCompleter!.isCompleted) {
      _totpCompleter!.completeError(Exception(message));
    }
  }

  void handleLoginError(String message) {
    _completeWithError(message);
  }

  void dispose() {
    _completeWithError('Authentication was cancelled.');
    _completeTotpWithError('Verification was cancelled.');
    _controller = null;
  }

  // temporary diagnostic method

  // Future<void> debugWebViewSession() async {
  //   if (_controller == null) return;
  //
  //   final result = await _controller!.runJavaScriptReturningResult('''
  //   (function() {
  //     try {
  //       const xhr = new XMLHttpRequest();
  //
  //       xhr.open(
  //         'POST',
  //         '/web/session/get_session_info',
  //         false
  //       );
  //
  //       xhr.withCredentials = true;
  //       xhr.setRequestHeader(
  //         'Content-Type',
  //         'application/json'
  //       );
  //
  //       xhr.send(JSON.stringify({
  //         jsonrpc: '2.0',
  //         method: 'call',
  //         params: {},
  //         id: 1
  //       }));
  //
  //       let data = {};
  //
  //       try {
  //         data = JSON.parse(xhr.responseText);
  //       } catch (e) {}
  //
  //       return JSON.stringify({
  //         status: xhr.status,
  //         uid: data.result?.uid ?? null,
  //         database: data.result?.db ?? null,
  //         error: data.error?.data?.message ?? null,
  //         response: xhr.responseText.substring(0, 1000)
  //       });
  //
  //     } catch (e) {
  //       return JSON.stringify({
  //         error: String(e)
  //       });
  //     }
  //   })();
  // ''');
  //
  //   debugPrint('WEBVIEW SESSION CHECK: $result');
  // }}
}
