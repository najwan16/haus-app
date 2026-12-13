import 'package:flutter_test/flutter_test.dart';
import 'package:haus/main.dart' as haus;

void main() {
  testWidgets('shows setup guidance when Supabase defines are missing', (
    tester,
  ) async {
    await haus.main();
    await tester.pump();

    expect(
      find.textContaining('Konfigurasi Supabase belum tersedia'),
      findsOneWidget,
    );
  });
}
