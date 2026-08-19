import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fewaste_app/main.dart';
import 'package:fewaste_app/core/theme/theme_provider.dart';
import 'package:fewaste_app/providers/auth_provider.dart';
import 'package:fewaste_app/providers/scan_provider.dart';
import 'package:fewaste_app/providers/vendor_provider.dart';

void main() {
  testWidgets('fewaste app renders auth screen by default', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ScanProvider()),
          ChangeNotifierProvider(create: (_) => VendorProvider()),
        ],
        child: const FewasteApp(),
      ),
    );

    // Verify brand title renders
    expect(find.text('fewaste'), findsOneWidget);
  });
}
