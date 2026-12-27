import 'dart:convert';

import '../models/template.dart';

/// Persona's hosted flow, as used inside a WebView.
/// https://docs.withpersona.com/hosted-flow-parameters
// With no redirect-uri, the hosted flow ends by navigating here, usually with no
// parameters. Never loaded: the WebView intercepts it.
const hostedFlowCallbackHost = 'personacallback';

Uri hostedFlowUrl(InquiryTemplate t) =>
    Uri.https('inquiry.withpersona.com', '/verify', {
      'is-webview': 'true',
      t.idType == TemplateIdType.templateVersion
              ? 'inquiry-template-version-id'
              : 'inquiry-template-id':
          t.id,
      // Deprecated in favour of environment-id, which templates don't store.
      'environment': t.environment.name,
      if (t.redirectUrl.isNotEmpty) 'redirect-uri': t.redirectUrl,
    });

/// Resumes an existing inquiry, which takes no template or environment.
Uri hostedFlowResumeUrl(String inquiryId, {String? token}) {
  final query = {'is-webview': 'true', 'inquiry-id': inquiryId};
  if (token != null) query['session-token'] = token;
  return Uri.https('inquiry.withpersona.com', '/verify', query);
}

bool isPersonaUrl(Uri url) =>
    url.scheme == 'https' &&
    (url.host == 'withpersona.com' || url.host.endsWith('.withpersona.com'));

sealed class HostedFlowResult {
  const HostedFlowResult();
}

class HostedFlowComplete extends HostedFlowResult {
  const HostedFlowComplete(this.inquiryId, this.status);
  final String? inquiryId;
  final String status;
}

class HostedFlowCanceled extends HostedFlowResult {
  const HostedFlowCanceled([this.inquiryId]);
  final String? inquiryId;
}

class HostedFlowError extends HostedFlowResult {
  const HostedFlowError(this.error);
  final String error;
}

/// Whether [url] has the scheme, host and path of [redirect].
bool _matchesRedirect(Uri url, String redirect) {
  final expected = Uri.tryParse(redirect);
  if (expected == null || !expected.hasScheme) return false;
  String path(Uri u) => u.path.isEmpty ? '/' : u.path;
  return url.scheme == expected.scheme &&
      url.host == expected.host &&
      path(url) == path(expected);
}

/// The result carried by the callback, or null if [url] is neither the default
/// callback nor [redirectUrl].
HostedFlowResult? parseHostedFlowRedirect(Uri url, {String? redirectUrl}) {
  final isDefault = url.scheme == 'https' && url.host == hostedFlowCallbackHost;
  if (!isDefault &&
      (redirectUrl == null || !_matchesRedirect(url, redirectUrl))) {
    return null;
  }
  final id =
      url.queryParameters['inquiry-id'] ??
      url.queryParameters['persona-inquiry-id'];
  final status = url.queryParameters['status'];
  if (status == 'canceled' || status == 'cancelled') {
    return HostedFlowCanceled(id);
  }
  return HostedFlowComplete(id, status ?? 'unknown');
}

const hostedFlowChannel = 'PersonaFlutter';

/// Forwards the page's `window.parent.postMessage` events, which are the only
/// source of the inquiry id and status, to [hostedFlowChannel].
const hostedFlowListenerScript =
    '''
if (!window.personaFlutterListening) {
  window.personaFlutterListening = true;
  window.addEventListener('message', (e) => {
    if (typeof e.data === 'string' && e.origin === window.location.origin) {
      $hostedFlowChannel.postMessage(e.data);
    }
  });
}
''';

/// The result of a lifecycle event message, or null for any other message.
HostedFlowResult? parseHostedFlowMessage(String message) {
  final Object? data;
  try {
    data = jsonDecode(message);
  } on FormatException {
    return null;
  }
  if (data is! Map<String, dynamic>) return null;
  final metadata = data['metadata'];
  final values = metadata is Map<String, dynamic>
      ? metadata
      : const <String, dynamic>{};
  final id = values['inquiryId'];
  final status = values['status'];
  final inquiryId = id is String ? id : null;
  return switch (data['name']) {
    'complete' => HostedFlowComplete(
      inquiryId,
      status is String ? status : 'unknown',
    ),
    'fail' => HostedFlowComplete(
      inquiryId,
      status is String ? status : 'failed',
    ),
    'exit' => HostedFlowCanceled(inquiryId),
    _ => null,
  };
}
