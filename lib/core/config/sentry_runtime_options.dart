import 'package:sentry_flutter/sentry_flutter.dart';

void sentryRuntimeOptions(SentryFlutterOptions options) {
  options.dsn = 'https://YOUR_DSN_HERE@sentry.io/PROJECT_ID';
  options.tracesSampleRate = 1.0;
  options.profilesSampleRate = 1.0;
  options.attachScreenshot = true;
  options.attachViewHierarchy = true;
  options.environment = const String.fromEnvironment('ENV', defaultValue: 'dev');
  options.release = 'service_hub@1.0.0+1';
  options.debug = false;
  options.enableAutoSessionTracking = true;
}
