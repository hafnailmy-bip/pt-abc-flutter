import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:pt_abc_absensi/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Aplikasi Absensi PT ABC berhasil dibuka',
      (WidgetTester tester) async {
    await tester.pumpWidget(const PTABCApp());

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(PTABCApp), findsOneWidget);
    expect(
        find.text('Selamat Datang di Sistem Absensi PT ABC'), findsOneWidget);
  });
}
