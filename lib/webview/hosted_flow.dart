import '../models/template.dart';

/// Persona's hosted flow, as used inside a WebView.
/// https://docs.withpersona.com/hosted-flow-parameters
// With no redirect-uri, the hosted flow ends by navigating here. Never loaded:
// the WebView intercepts it.
const hostedFlowCallbackHost = 'personacallback';

Uri hostedFlowUrl(InquiryTemplate t) =>
    Uri.https('inquiry.withpersona.com', '/verify', {
      'is-webview': 'true',
      t.idType == TemplateIdType.templateVersion
          ? 'inquiry-template-version-id'
          : 'inquiry-template-id': t.id,
      // Deprecated in favour of environment-id, which templates don't store.
      'environment': t.environment.name,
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
  final String inquiryId;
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

/// The result carried by the callback, or null if [url] is not it.
HostedFlowResult? parseHostedFlowRedirect(Uri url) {
  if (url.scheme != 'https' || url.host != hostedFlowCallbackHost) return null;
  final id =
      url.queryParameters['inquiry-id'] ??
      url.queryParameters['persona-inquiry-id'];
  final status = url.queryParameters['status'];
  if (status == 'canceled' || status == 'cancelled') {
    return HostedFlowCanceled(id);
  }
  if (id == null || id.isEmpty) return const HostedFlowCanceled();
  return HostedFlowComplete(id, status ?? 'unknown');
}
