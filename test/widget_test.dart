import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persona_flutter_test/main.dart';
import 'package:persona_flutter_test/models/template.dart';
import 'package:persona_flutter_test/storage/template_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('detectIdType', () {
    expect(detectIdType('itmpl_abc'), TemplateIdType.template);
    expect(detectIdType('itmplv_abc'), TemplateIdType.templateVersion);
    expect(detectIdType('inq_abc'), isNull);
  });

  testWidgets('add and delete a template', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TemplateStore();
    await tester.pumpWidget(PersonaTemplateApp(store: store));
    await tester.pumpAndSettle();
    expect(find.textContaining('No templates'), findsOneWidget);

    await tester.tap(find.byTooltip('Add template'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('idField')), 'bad_id');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Must start with itmpl_ or itmplv_'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('idField')), 'itmplv_123');
    await tester.pump();
    expect(find.text('Detected: template version id'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('nameField')), 'KYC');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('KYC'), findsOneWidget);
    expect(find.text('itmplv_123'), findsOneWidget);
    expect((await store.load()).single.id, 'itmplv_123');

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('KYC'), findsNothing);
    expect(await store.load(), isEmpty);
  });
}
