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

  testWidgets('start from inquiry ID screen validates input', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(PersonaTemplateApp(store: TemplateStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Add template ID'), findsOneWidget);
    await tester.tap(find.text('Start from inquiry ID'));
    await tester.pumpAndSettle();

    bool enabled() => tester
        .widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text('Start Inquiry'),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        )
        .enabled;

    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(enabled(), isFalse);

    final field = find.byKey(const Key('inquiryIdField'));
    await tester.enterText(field, 'itmpl_1');
    await tester.pump();
    expect(find.text('Must start with inq_'), findsOneWidget);
    expect(enabled(), isFalse);

    await tester.enterText(field, '  inq_123 ');
    await tester.pump();
    expect(find.text('Must start with inq_'), findsNothing);
    expect(enabled(), isTrue);
  });

  testWidgets('add and delete a template', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = TemplateStore();
    await tester.pumpWidget(PersonaTemplateApp(store: store));
    await tester.pumpAndSettle();
    expect(find.textContaining('No templates'), findsOneWidget);

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add template ID'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('idField')), 'bad_id');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Must start with itmpl_ or itmplv_'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('idField')), 'itmplv_123');
    await tester.pump();
    expect(find.text('Detected: template version id'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('nameField')), 'KYC');
    final redirect = find.byKey(const Key('redirectField'));
    await tester.enterText(redirect, 'example.com/done');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Must be a full URL'), findsOneWidget);
    await tester.enterText(redirect, ' myapp://done ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('KYC'), findsOneWidget);
    expect(find.text('itmplv_123'), findsOneWidget);
    expect((await store.load()).single.id, 'itmplv_123');

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    // The WebView switch persists and survives editing.
    await tester.tap(find.text('WebView'));
    await tester.pumpAndSettle();
    expect((await store.load()).single.webview, isTrue);
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await store.load()).single.webview, isTrue);
    expect((await store.load()).single.redirectUrl, 'myapp://done');

    await tester.tap(find.text('Delete template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('KYC'), findsNothing);
    expect(await store.load(), isEmpty);
  });
}
