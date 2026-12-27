import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:persona_flutter/persona_flutter.dart';
import 'package:persona_flutter/src/platform/persona_platform_interface.dart';
import 'package:persona_flutter_test/main.dart';
import 'package:persona_flutter_test/models/history_entry.dart';
import 'package:persona_flutter_test/storage/history_store.dart';
import 'package:persona_flutter_test/storage/template_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePersona extends PersonaPlatformInterface {
  final events = StreamController<InquiryEvent>.broadcast();

  @override
  Stream<InquiryEvent> get onEvent => events.stream;

  @override
  Future<void> init({required InquiryConfiguration configuration}) async {}

  @override
  Future<void> start() async {}

  @override
  Future<void> dispose() async {}
}

HistoryEntry _entry(String? id) => HistoryEntry(
  outcome: HistoryOutcome.complete,
  mode: InquiryMode.webview,
  time: DateTime.utc(2026, 1, 2, 3, 4),
  status: 'completed',
  inquiryId: id,
  templateName: 'KYC',
  templateId: 'itmpl_1',
);

Future<void> _openMenuItem(WidgetTester tester, String item) async {
  await tester.tap(find.byTooltip('Menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('persists newest first, capped', () async {
    final store = HistoryStore();
    expect(await store.load(), isEmpty);
    for (var i = 0; i <= HistoryStore.maxEntries; i++) {
      await store.add(_entry('inq_$i'));
    }
    final entries = await store.load();
    expect(entries, hasLength(HistoryStore.maxEntries));
    expect(entries.first.toJson(), _entry('inq_100').toJson());
    expect(entries.last.inquiryId, 'inq_1');
    await store.clear();
    expect(await store.load(), isEmpty);
  });

  testWidgets('history screen lists, copies and clears', (tester) async {
    final copied = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text']);
        }
        return null;
      },
    );
    await HistoryStore().add(_entry('inq_1'));
    await tester.pumpWidget(PersonaTemplateApp(store: TemplateStore()));
    await tester.pumpAndSettle();
    await _openMenuItem(tester, 'History');

    expect(find.text('inq_1'), findsOneWidget);
    expect(
      find.text(
        'complete: completed\nKYC (itmpl_1)\n2026-01-02 03:04:00 UTC · WebView',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('inq_1'));
    await tester.pump();
    expect(copied, ['inq_1']);

    await tester.tap(find.byTooltip('Clear history'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('No inquiries yet.'), findsOneWidget);
    expect(await HistoryStore().load(), isEmpty);
  });

  testWidgets('a run is recorded once, without the session token', (
    tester,
  ) async {
    final persona = _FakePersona();
    final original = PersonaPlatformInterface.instance;
    PersonaPlatformInterface.instance = persona;
    addTearDown(() => PersonaPlatformInterface.instance = original);

    await tester.pumpWidget(PersonaTemplateApp(store: TemplateStore()));
    await tester.pumpAndSettle();
    await _openMenuItem(tester, 'Start from inquiry ID');
    await tester.enterText(find.byKey(const Key('inquiryIdField')), 'inq_9');
    await tester.enterText(find.byKey(const Key('sessionField')), 'secret');
    await tester.pump();
    await tester.tap(find.text('Start Inquiry'));
    await tester.pump();

    persona.events.add(InquiryError(error: 'boom'));
    persona.events.add(InquiryCanceled());
    await tester.pumpAndSettle();

    final entry = (await HistoryStore().load()).single;
    expect(entry.outcome, HistoryOutcome.error);
    expect(entry.mode, InquiryMode.native);
    expect(entry.inquiryId, 'inq_9');
    expect(entry.templateId, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('inquiry_history'), isNot(contains('secret')));
  });
}
