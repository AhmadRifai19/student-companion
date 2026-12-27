import 'package:flutter_test/flutter_test.dart';
import 'package:student_companion/main.dart';

void main() {
  testWidgets('App renders with 4 bottom tabs after splash', (WidgetTester tester) async {
    await tester.pumpWidget(const StudentCompanionApp());
    
    // Splash screen animation takes ~3 seconds total + sequence
    // Pump enough frames to get past splash
    await tester.pumpAndSettle(const Duration(seconds: 5));

    expect(find.text('Beranda'), findsWidgets);
    expect(find.text('Jadwal'), findsWidgets);
    expect(find.text('Tugas'), findsWidgets);
    expect(find.text('Keuangan'), findsWidgets);
  });
}
