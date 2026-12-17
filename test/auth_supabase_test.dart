import 'dart:convert';

import 'package:campus_app/features/auth/repositories/auth_repository.dart';
import 'package:campus_app/features/auth/repositories/supabase_auth_repository.dart';
import 'package:campus_app/shared/models/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _uid = '00000000-0000-4000-8000-0000000000aa';
const _email = 'mahasiswa@kampusone.test';

/// A fake Supabase backend: GoTrue password grant, PostgREST profiles, logout.
class _Backend {
  http.Response Function() token = _session;
  Object? profileError;
  List<Map<String, dynamic>> students = [
    {
      'nim': 'NIM-UJI',
      'entry_year': 2024,
      'study_programs': {'name': 'Informatika'},
    },
  ];
  Object? logoutError;
  List<Map<String, dynamic>> profiles = [
    {
      'id': _uid,
      'full_name': 'Mahasiswa Uji',
      'role': 'student',
      'active': true,
    },
  ];
  final calls = <String>[];
  String? signedInEmail;

  late final client = SupabaseClient(
    'http://kampusone.test',
    'sb_publishable_test',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((request) async {
      final response = _route(request);
      // PostgREST reads the request back from the response.
      return http.Response.bytes(
        response.bodyBytes,
        response.statusCode,
        headers: response.headers,
        request: request,
      );
    }),
  );

  http.Response _route(http.Request request) {
    calls.add('${request.method} ${request.url.path}');
    switch (request.url.path) {
      case '/auth/v1/token':
        signedInEmail = (jsonDecode(request.body) as Map)['email'] as String;
        return token();
      case '/rest/v1/profiles':
        if (profileError case final error?) throw error;
        return _json(profiles, 200);
      case '/rest/v1/students':
        return _json(students, 200);
      case '/auth/v1/logout':
        if (logoutError case final error?) throw error;
        return http.Response('', 204);
    }
    return http.Response('not found', 404);
  }

  late final repository = SupabaseAuthRepository(client);

  static http.Response _session() {
    final exp = DateTime.now().add(const Duration(hours: 1));
    String part(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    final jwt = [
      part({'alg': 'HS256', 'typ': 'JWT'}),
      part({
        'sub': _uid,
        'role': 'authenticated',
        'exp': exp.millisecondsSinceEpoch ~/ 1000,
      }),
      'signature',
    ].join('.');
    return _json({
      'access_token': jwt,
      'token_type': 'bearer',
      'expires_in': 3600,
      'expires_at': exp.millisecondsSinceEpoch ~/ 1000,
      'refresh_token': 'refresh-token',
      'user': {
        'id': _uid,
        'aud': 'authenticated',
        'role': 'authenticated',
        'email': _email,
        'app_metadata': <String, dynamic>{},
        'user_metadata': <String, dynamic>{},
        'created_at': '2026-12-16T00:00:00Z',
      },
    }, 200);
  }

  static http.Response authError(int status, String code) =>
      _json({'code': code, 'msg': 'backend detail'}, status);

  static http.Response _json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {
      'content-type': 'application/json',
      'x-supabase-api-version': '2024-01-01',
    },
  );
}

Matcher _fails(AuthFailureReason reason) =>
    throwsA(isA<AuthFailure>().having((f) => f.reason, 'reason', reason));

void main() {
  late _Backend backend;
  setUp(() => backend = _Backend());
  tearDown(() => backend.client.dispose());

  group('SupabaseAuthRepository', () {
    test('maps an active profile to the session account', () async {
      final account = await backend.repository.signIn(
        '  Mahasiswa@KampusOne.test ',
        'secret',
      );
      expect(backend.signedInEmail, _email);
      expect(account.profileId, _uid);
      expect(account.role, UserRole.student);
      expect(account.profile?.fullName, 'Mahasiswa Uji');
      expect(account.profile?.email, _email);
      expect(backend.client.auth.currentSession, isNotNull);
    });

    test('missing academic identity drops the session', () async {
      backend.students = [];
      await expectLater(
        backend.repository.signIn(_email, 'test-password'),
        _fails(AuthFailureReason.academicIdentityMissing),
      );
      expect(backend.client.auth.currentSession, isNull);
    });

    test('maps each campus role explicitly', () {
      expect(roleFromBackend('student'), UserRole.student);
      expect(roleFromBackend('lecturer'), UserRole.lecturer);
      expect(roleFromBackend('admin'), UserRole.admin);
      expect(roleFromBackend('dean'), isNull);
      expect(roleFromBackend(null), isNull);
    });

    test('wrong password is an invalid credential', () async {
      backend.token = () => _Backend.authError(400, 'invalid_credentials');
      await expectLater(
        backend.repository.signIn(_email, 'wrong'),
        _fails(AuthFailureReason.invalidCredentials),
      );
      expect(backend.client.auth.currentSession, isNull);
    });

    test('rate limit, unconfirmed email and server error are told apart', () {
      AuthFailureReason reason(AuthException e) => authFailureReason(e);
      expect(
        reason(const AuthApiException('', statusCode: '429')),
        AuthFailureReason.rateLimited,
      );
      expect(
        reason(const AuthApiException('', code: 'email_not_confirmed')),
        AuthFailureReason.accountUnavailable,
      );
      expect(
        reason(AuthRetryableFetchException(message: '', statusCode: '503')),
        AuthFailureReason.unexpected,
      );
      expect(
        reason(AuthRetryableFetchException(message: 'offline')),
        AuthFailureReason.network,
      );
    });

    test('unreachable auth server is a network failure', () async {
      backend.token = () => throw http.ClientException('offline');
      await expectLater(
        backend.repository.signIn(_email, 'secret'),
        _fails(AuthFailureReason.network),
      );
    });

    for (final (label, rows) in [
      ('missing profile', <Map<String, dynamic>>[]),
      (
        'inactive profile',
        [
          {'id': _uid, 'full_name': 'X', 'role': 'student', 'active': false},
        ],
      ),
    ]) {
      test('$label is refused and the session is dropped', () async {
        backend.profiles = rows;
        await expectLater(
          backend.repository.signIn(_email, 'secret'),
          _fails(AuthFailureReason.accountUnavailable),
        );
        expect(backend.client.auth.currentSession, isNull);
        expect(backend.calls, contains('POST /auth/v1/logout'));
      });
    }

    test('unknown role is a compatibility error', () async {
      backend.profiles = [
        {'id': _uid, 'full_name': 'X', 'role': 'dean', 'active': true},
      ];
      await expectLater(
        backend.repository.signIn(_email, 'secret'),
        _fails(AuthFailureReason.invalidRole),
      );
      expect(backend.client.auth.currentSession, isNull);
    });

    test('network loss while reading the profile drops the session', () async {
      backend.profileError = http.ClientException('offline');
      await expectLater(
        backend.repository.signIn(_email, 'secret'),
        _fails(AuthFailureReason.network),
      );
      expect(backend.client.auth.currentSession, isNull);
    });

    test('restore reads the stored session and sign-out ends it', () async {
      expect(await backend.repository.restoreSession(), isNull);
      await backend.repository.signIn(_email, 'secret');
      final restored = await backend.repository.restoreSession();
      expect(restored?.role, UserRole.student);

      final ended = backend.repository.sessionEnded.first;
      await backend.repository.signOut();
      await ended.timeout(const Duration(seconds: 2));
      expect(backend.client.auth.currentSession, isNull);
      expect(await backend.repository.restoreSession(), isNull);
    });

    test('restore keeps the stored session while offline', () async {
      await backend.repository.signIn(_email, 'secret');
      backend.profileError = http.ClientException('offline');
      expect(await backend.repository.restoreSession(), isNull);
      expect(backend.client.auth.currentSession, isNotNull);
    });

    test('restore drops a session whose profile was deactivated', () async {
      await backend.repository.signIn(_email, 'secret');
      backend.profiles = [];
      expect(await backend.repository.restoreSession(), isNull);
      expect(backend.client.auth.currentSession, isNull);
    });

    test('an old sign-out replayed to a new listener is ignored', () async {
      await backend.repository.signIn(_email, 'secret');
      await backend.repository.signOut();
      await backend.repository.signIn(_email, 'secret');
      var ended = false;
      final sub = backend.repository.sessionEnded.listen((_) => ended = true);
      addTearDown(sub.cancel);
      await pumpEventQueue();
      expect(ended, isFalse);
    });

    test('sign-out succeeds locally when the server is unreachable', () async {
      await backend.repository.signIn(_email, 'secret');
      backend.logoutError = http.ClientException('offline');
      await backend.repository.signOut();
      expect(backend.calls, contains('POST /auth/v1/logout'));
      expect(backend.client.auth.currentSession, isNull);
    });
  });
}
