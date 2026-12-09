import 'package:flutter_test/flutter_test.dart';
import 'package:companyconstructionandsitemanagement/main.dart';

void main() {
  testWidgets('CompanyApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CompanyApp());
    expect(find.text('Company Portal'), findsOneWidget);
  });
}
