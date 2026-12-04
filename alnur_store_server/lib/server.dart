import 'dart:io';

import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/email.dart';

import 'src/generated/endpoints.dart';
import 'src/generated/protocol.dart';
import 'src/nupe/nupe_listener_service.dart';
import 'src/security/admin_auth.dart';
import 'src/security/http_security.dart';
import 'src/util/cloudflare_r2_config.dart';
import 'src/util/email_service.dart';
import 'src/web/routes/app_config_route.dart';
import 'src/web/routes/nupe_media.dart';
import 'src/web/routes/nupe_songs_api_route.dart';
import 'src/web/routes/root.dart';

/// The starting point of the Serverpod server.
void run(List<String> args) async {
  // Initialize Serverpod and connect it with your generated code.
  // CORS: Serverpod's default is `Access-Control-Allow-Origin: *`. We drop
  // that default here and let HttpSecurity.apiMiddleware echo back only
  // trusted origins (see lib/src/security/http_security.dart).
  final pod = Serverpod(
    args,
    Protocol(),
    Endpoints(),
    httpResponseHeaders: Headers.build((mh) {
      mh.accessControlAllowMethods = AccessControlAllowMethodsHeader.methods([
        Method.post,
      ]);
    }),
    // Preflight (OPTIONS) is answered by Serverpod before any middleware,
    // so it stays permissive. The real response only carries an
    // Access-Control-Allow-Origin for trusted origins, so untrusted sites
    // can never read API responses (and there are no cookies to abuse).
    httpOptionsResponseHeaders: Headers.build((mh) {
      mh.accessControlAllowOrigin =
          const AccessControlAllowOriginHeader.wildcard();
      mh.accessControlAllowHeaders = AccessControlAllowHeadersHeader.headers(
        [
          'Content-Type',
          'Authorization',
          'Accept',
          'User-Agent',
          'X-Requested-With',
        ],
      );
    }),
  );

  // Initialize Cloudflare R2 cloud storage (falls back gracefully to database storage if credentials are not yet set)
  CloudflareR2Setup.configure(pod);

  // Initialize authentication services for the server.
  // Token managers will be used to validate and issue authentication keys,
  // and the identity providers will be the authentication options available for users.
  pod.initializeAuthServices(
    tokenManagerBuilders: [
      // Use JWT for authentication keys towards the server.
      JwtConfigFromPasswords(),
    ],
    identityProviderBuilders: [
      // Configure the email identity provider for email/password authentication.
      EmailIdpConfigFromPasswords(
        sendRegistrationVerificationCode: _sendRegistrationCode,
        sendPasswordResetVerificationCode: _sendPasswordResetCode,
        onAfterAccountCreated: _sendWelcomeEmail,
      ),
    ],
  );

  // Recognise Al-Nur admin tokens (scope `alnur.admin`) before the JWT
  // handler, and skip JWT parsing for Nupe listener tokens (they are checked
  // by the Nupe routes themselves).
  final jwtHandler = pod.authenticationHandler;
  pod.authenticationHandler = (session, token) async {
    if (AlnurAdminAuth.looksLikeAdminToken(token)) {
      return AlnurAdminAuth.authenticate(token);
    }
    if (NupeListenerService.looksLikeListenerToken(token)) return null;
    return jwtHandler?.call(session, token);
  };

  // Security headers + CORS origin allowlist on both servers.
  pod.server.addMiddleware(HttpSecurity.apiMiddleware);
  pod.webServer.addMiddleware(HttpSecurity.webMiddleware, '/');

  // Setup a default page at the web root.
  // These are used by the default page.
  pod.webServer.addRoute(RootRoute(), '/');
  pod.webServer.addRoute(RootRoute(), '/index.html');

  // Serve all files in the web/static relative directory under /.
  // These are used by the default web page.
  final root = Directory(Uri(path: 'web/static').toFilePath());
  pod.webServer.addRoute(StaticRoute.directory(root));

  // Setup the app config route.
  // We build this configuration based on the servers api url and serve it to
  // the flutter app.
  pod.webServer.addRoute(
    AppConfigRoute(apiConfig: pod.config.apiServer),
    '/app/assets/assets/config.json',
  );

  // Setup the executive Admin panel routes.
  final adminFile = File(Uri(path: 'web/admin/index.html').toFilePath());
  // no-cache: browsers must revalidate (cheap via ETag) so redesigns show up
  // immediately after a deploy instead of serving a stale cached copy.
  pod.webServer.addRoute(
    StaticRoute.file(
      adminFile,
      cacheControlFactory: StaticRoute.privateNoCache(),
    ),
    '/admin/**',
  );

  // Setup the executive Nupe Songs Studio & CMS routes.
  final nupeAdminFile = File(
    Uri(path: 'web/nupe-admin/index.html').toFilePath(),
  );
  pod.webServer.addRoute(
    StaticRoute.file(
      nupeAdminFile,
      cacheControlFactory: StaticRoute.privateNoCache(),
    ),
    '/nupe-admin/**',
  );

  // Setup Nupe Songs REST API endpoints
  pod.webServer.addRoute(NupeSongsApiRoute(), '/api/**');

  // Uploaded Nupe songs / artwork stored in Serverpod database storage.
  pod.webServer.addRoute(NupeMediaRoute(), '/media/**');

  // The Nupe Songs listener website (Flutter web build of the Nupe Songs app,
  // built with --base-href /nupe/). Linked from the Studio's "Live" badge.
  final nupeWebDir = Directory(Uri(path: 'web/nupe').toFilePath());
  if (nupeWebDir.existsSync()) {
    pod.webServer.addRoute(FlutterRoute(nupeWebDir), '/nupe');
  }

  // Checks if the flutter web app has been built and serves it if it has.
  final appDir = Directory(Uri(path: 'web/app').toFilePath());
  if (appDir.existsSync()) {
    // Serve the flutter web app under the /app path.
    pod.webServer.addRoute(
      FlutterRoute(
        Directory(
          Uri(path: 'web/app').toFilePath(),
        ),
      ),
      '/app',
    );
  } else {
    // If the flutter web app has not been built, serve the build app page.
    pod.webServer.addRoute(
      StaticRoute.file(
        File(
          Uri(path: 'web/pages/build_flutter_app.html').toFilePath(),
        ),
      ),
      '/app/**',
    );
  }

  // Start the server.
  await pod.start();
}

Future<void> _sendRegistrationCode(
  Session session, {
  required String email,
  required UuidValue accountRequestId,
  required String verificationCode,
  required Transaction? transaction,
}) async {
  await EmailService.sendRegistrationOtp(
    session,
    email: email,
    code: verificationCode,
  );
}

Future<void> _sendPasswordResetCode(
  Session session, {
  required String email,
  required UuidValue passwordResetRequestId,
  required String verificationCode,
  required Transaction? transaction,
}) async {
  await EmailService.sendPasswordResetOtp(
    session,
    email: email,
    code: verificationCode,
  );
}

Future<void> _sendWelcomeEmail(
  Session session, {
  required String email,
  required UuidValue authUserId,
  required UuidValue emailAccountId,
  required Transaction? transaction,
}) async {
  final cleanEmail = email.trim().toLowerCase();
  try {
    final existing = await UserAccountInfo.db.findFirstRow(
      session,
      where: (t) => t.userEmail.equals(cleanEmail),
      transaction: transaction,
    );
    if (existing == null) {
      final name = cleanEmail.contains('@')
          ? cleanEmail.split('@')[0]
          : 'Valued Customer';
      await UserAccountInfo.db.insertRow(
        session,
        UserAccountInfo(
          userEmail: cleanEmail,
          fullName: name,
          preferredCurrency: 'NGN',
        ),
        transaction: transaction,
      );
    }
  } catch (e) {
    session.log('[Server] Notice auto-creating user account info: $e');
  }

  await EmailService.sendWelcomeEmail(
    session,
    email: email,
  );
}
