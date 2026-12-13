import 'package:flutter_test/flutter_test.dart';
import 'package:haus/main.dart' as haus;

void main() {
  testWidgets('offers local demo when Supabase defines are missing', (
    tester,
  ) async {
    await haus.main();
    await tester.pump();

    expect(find.text('Jelajahi Demo'), findsOneWidget);
    expect(find.textContaining('Supabase belum dikonfigurasi'), findsOneWidget);

    final demoButton = find.text('Jelajahi Demo');
    await tester.ensureVisible(demoButton);
    await tester.tap(demoButton);
    await tester.pump();
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.textContaining('Mode Demo aktif'), findsOneWidget);
    expect(find.text('Air tercatat hari ini'), findsOneWidget);
  });
}
