import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:odoo_rpc/odoo_rpc.dart';

class AuthService {
  Future<({OdooClient client, OdooSession session})> login({
    required String serverUrl,
    required String database,
    required String username,
    required String password,
  }) async {
    final client = OdooClient(serverUrl);

    try {
      final session = await client.authenticate(
        database,
        username,
        password,
      );

      return (client: client, session: session);
    } catch (e) {
      client.close();
      rethrow;
    }
  }

  Future<({OdooClient client, OdooSession session})>
  loginWithSessionId({
    required String serverUrl,
    required String database,
    required String sessionId,
  }) async {
    final uri = Uri.parse('$serverUrl/web/session/get_session_info');

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Cookie': 'session_id=$sessionId',
      },
      body: jsonEncode({
        'jsonrpc': '2.0',
        'method': 'call',
        'params': {},
        'id': 1,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Unable to retrieve Odoo session information.',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    debugPrint('SESSION INFO STATUS: ${response.statusCode}');
    debugPrint('SESSION INFO RESPONSE: ${response.body}');

    if (decoded['error'] != null) {
      debugPrint('ODOO SESSION ERROR: ${decoded['error']}');
      throw Exception('Odoo session validation failed.');
    }

    if (decoded['result'] == null) {
      throw Exception('Odoo returned no session information.');
    }

    final sessionInfo =
    Map<String, dynamic>.from(decoded['result']);

    // Add the session cookie to the session information.
    sessionInfo['id'] = sessionId;

    final session = OdooSession.fromSessionInfo(sessionInfo);

    debugPrint(
      'SESSION ID MATCHES: ${session.id == sessionId}',
    );

    final client = OdooClient(
      serverUrl,
      sessionId: session,
    );

      return (client: client, session: session);
  }
}

