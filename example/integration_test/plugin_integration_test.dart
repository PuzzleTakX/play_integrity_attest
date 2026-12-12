import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:play_integrity_attest_example/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // A real Play verdict needs a Play-installed build and a configured backend.
  // This smoke test deliberately does not pretend to verify a physical device.
  testWidgets('verification form opens', (tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Cloud project number'), findsOneWidget);
    expect(find.text('Check device'), findsNWidgets(2));
  });
}
