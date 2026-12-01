import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:school_attendance_app/main.dart';

void main() {
  testWidgets('SchoolAttendance app smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    // Construit l'application et déclenche un rendu initial
    await tester.pumpWidget(const SchoolAttendanceApp());

    // Vérifie que l'écran de démarrage affiche le nom de l'application
    expect(find.text('SchoolAttendance'), findsOneWidget);
  });
}
