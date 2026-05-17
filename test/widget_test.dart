import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:service_hub/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ServiceHubApp bootstraps', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const ServiceHubApp());
    await tester.pump();

    expect(find.text('ServiceHub'), findsOneWidget);
  });
}
