import 'package:flutter_test/flutter_test.dart';
import 'package:persona_flutter_test/models/template.dart';
import 'package:persona_flutter_test/storage/template_store.dart';
import 'package:persona_flutter_test/webview/hosted_flow.dart';
import 'package:shared_preferences/shared_preferences.dart';

InquiryTemplate _template(String id, TemplateEnv env) =>
    InquiryTemplate(id: id, name: 'n', colorValue: 0, environment: env);

void main() {
  test('URL for a template id', () {
    final url = hostedFlowUrl(_template('itmpl_1', TemplateEnv.sandbox));
    expect(url.origin, 'https://inquiry.withpersona.com');
    expect(url.path, '/verify');
    expect(url.queryParameters, {
      'is-webview': 'true',
      'inquiry-template-id': 'itmpl_1',
      'environment': 'sandbox',
    });
  });

  test('URL for a template version id', () {
    final q = hostedFlowUrl(_template('itmplv_1', TemplateEnv.production))
        .queryParameters;
    expect(q['inquiry-template-version-id'], 'itmplv_1');
    expect(q.containsKey('inquiry-template-id'), isFalse);
    expect(q['environment'], 'production');
  });

  test('URL for an existing inquiry', () {
    expect(hostedFlowResumeUrl('inq_1').queryParameters, {
      'is-webview': 'true',
      'inquiry-id': 'inq_1',
    });
    final q = hostedFlowResumeUrl('inq_1', token: 'a+b&c').queryParameters;
    expect(q['session-token'], 'a+b&c');
  });

  test('redirect parsing', () {
    HostedFlowResult? parse(String s) => parseHostedFlowRedirect(Uri.parse(s));

    const callback = 'https://$hostedFlowCallbackHost';
    final done = parse('$callback?inquiry-id=inq_1&status=failed');
    expect(done, isA<HostedFlowComplete>());
    expect((done as HostedFlowComplete).inquiryId, 'inq_1');
    expect(done.status, 'failed');
    final alt = parse('$callback/?persona-inquiry-id=inq_2&status=completed');
    expect((alt as HostedFlowComplete).inquiryId, 'inq_2');
    expect((parse(callback) as HostedFlowComplete).status, 'unknown');
    expect(
      parse('$callback?inquiry-id=inq_1&status=canceled'),
      isA<HostedFlowCanceled>(),
    );
    expect(parse('https://inquiry.withpersona.com/verify'), isNull);
  });

  test('custom redirect URL', () {
    const redirect = 'https://example.com/done';
    final t = _template('itmpl_1', TemplateEnv.sandbox);
    final url = hostedFlowUrl(t.copyWith(redirectUrl: redirect));
    expect(url.queryParameters['redirect-uri'], redirect);

    HostedFlowResult? parse(String s, [String r = redirect]) =>
        parseHostedFlowRedirect(Uri.parse(s), redirectUrl: r);

    final done = parse('$redirect?inquiry-id=inq_1&status=completed');
    expect((done as HostedFlowComplete).inquiryId, 'inq_1');
    expect(done.status, 'completed');
    expect(parse('http://example.com/done'), isNull);
    expect(parse('https://evil.test/done'), isNull);
    expect(parse('https://example.com/other'), isNull);
    expect(parse('https://$hostedFlowCallbackHost'), isNotNull);
    expect(parse('myapp://cb/?inquiry-id=inq_1', 'myapp://cb'), isNotNull);
  });

  test('redirect URL validation and persistence', () async {
    expect(isValidRedirectUrl(''), isTrue);
    expect(isValidRedirectUrl('https://example.com'), isTrue);
    expect(isValidRedirectUrl('myapp://done'), isTrue);
    expect(isValidRedirectUrl('example.com'), isFalse);
    expect(isValidRedirectUrl('https:'), isFalse);

    SharedPreferences.setMockInitialValues({});
    final store = TemplateStore();
    final t = _template('itmpl_1', TemplateEnv.sandbox);
    await store.save([t.copyWith(redirectUrl: 'myapp://done')]);
    final saved = (await store.load()).single;
    expect(saved.redirectUrl, 'myapp://done');
    expect(saved.copyWith(webview: true).redirectUrl, 'myapp://done');
  });

  test('event message parsing', () {
    final done = parseHostedFlowMessage(
      '{"name":"complete","metadata":'
      '{"inquiryId":"inq_1","status":"completed"}}',
    ) as HostedFlowComplete;
    expect(done.inquiryId, 'inq_1');
    expect(done.status, 'completed');
    expect(
      parseHostedFlowMessage('{"name":"exit","metadata":{}}'),
      isA<HostedFlowCanceled>(),
    );
    expect(parseHostedFlowMessage('{"name":"ready"}'), isNull);
    expect(parseHostedFlowMessage('not json'), isNull);
  });

  test('only https Persona hosts are trusted', () {
    bool trusted(String s) => isPersonaUrl(Uri.parse(s));

    expect(trusted('https://inquiry.withpersona.com/verify'), isTrue);
    expect(trusted('https://withpersona.com'), isTrue);
    expect(trusted('http://inquiry.withpersona.com'), isFalse);
    expect(trusted('https://evilwithpersona.com'), isFalse);
    expect(trusted('https://withpersona.com.evil.test'), isFalse);
  });

  test('webview flag persists and defaults to false', () async {
    SharedPreferences.setMockInitialValues({
      'inquiry_templates':
          '[{"id":"itmpl_1","name":"n","color":0,"environment":"sandbox"}]',
    });
    final store = TemplateStore();
    final old = (await store.load()).single;
    expect(old.webview, isFalse);

    await store.save([old.copyWith(webview: true)]);
    final saved = (await store.load()).single;
    expect(saved.webview, isTrue);
    expect(saved.copyWith(environment: TemplateEnv.production).webview, isTrue);
  });
}
