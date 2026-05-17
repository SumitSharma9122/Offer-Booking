class GoogleAuthConfig {
  static const String _webClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const String _serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static String? get webClientId {
    final value = _webClientId.trim();
    return value.isEmpty ? null : value;
  }

  static String? get serverClientId {
    final value = _serverClientId.trim();
    return value.isEmpty ? null : value;
  }

  static bool get isConfigured => webClientId != null;

  static const String webConfigurationHelp =
      'Google sign-in tabhi chalega jab real Google OAuth Web Client ID add hoga. '
      'Pehle backend/.env me GOOGLE_WEB_CLIENT_ID bharo, phir app ko start_app.bat '
      'ya flutter run --dart-define=GOOGLE_WEB_CLIENT_ID=... se dobara chalao.';
}
