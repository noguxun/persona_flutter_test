import 'dart:async';

import 'package:flutter/material.dart';
import 'package:persona_flutter/persona_flutter.dart';

import '../models/history_entry.dart';
import '../models/template.dart';
import '../storage/history_store.dart';
import '../webview/hosted_flow.dart';
import 'hosted_flow_screen.dart';

/// Runs an inquiry (native SDK or WebView) for a screen and reports the result.
mixin InquiryRunner<T extends StatefulWidget> on State<T> {
  final _subs = <StreamSubscription<dynamic>>[];
  bool _started = false;

  /// The run in progress, until its first result is recorded.
  ({InquiryMode mode, InquiryTemplate? template, String? inquiryId})? _run;

  @override
  void initState() {
    super.initState();
    _subs.add(
      PersonaInquiry.onComplete.listen((e) => _complete(e.status, e.inquiryId)),
    );
    _subs.add(PersonaInquiry.onCanceled.listen((e) => _canceled(e.inquiryId)));
    _subs.add(PersonaInquiry.onError.listen((e) => _error(e.error)));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _disposeInquiry();
    super.dispose();
  }

  /// [template] and [inquiryId] describe the run in the history.
  Future<void> startNative(
    InquiryConfiguration configuration, {
    InquiryTemplate? template,
    String? inquiryId,
  }) async {
    _disposeInquiry();
    _run = (mode: InquiryMode.native, template: template, inquiryId: inquiryId);
    await PersonaInquiry.init(configuration: configuration);
    _started = true;
    await PersonaInquiry.start();
  }

  Future<void> startWebView(
    Uri url, {
    InquiryTemplate? template,
    String? inquiryId,
  }) async {
    _disposeInquiry();
    _run = (
      mode: InquiryMode.webview,
      template: template,
      inquiryId: inquiryId,
    );
    final result = await Navigator.of(context).push<HostedFlowResult>(
      MaterialPageRoute(builder: (_) => HostedFlowScreen(url: url)),
    );
    switch (result) {
      case HostedFlowComplete(:final status, :final inquiryId):
        _complete(status, inquiryId);
      case HostedFlowCanceled(:final inquiryId):
        _canceled(inquiryId);
      case HostedFlowError(:final error):
        _error(error);
      case null:
        break;
    }
  }

  void _disposeInquiry() {
    if (_started) {
      _started = false;
      PersonaInquiry.dispose();
    }
  }

  void _record(HistoryOutcome outcome, {String? status, String? inquiryId}) {
    final run = _run;
    if (run == null) return;
    _run = null;
    unawaited(
      HistoryStore().add(
        HistoryEntry(
          outcome: outcome,
          mode: run.mode,
          time: DateTime.now(),
          status: status,
          inquiryId: inquiryId ?? run.inquiryId,
          templateName: run.template?.name,
          templateId: run.template?.id,
        ),
      ),
    );
  }

  void _complete(Object? status, String? inquiryId) {
    _record(
      HistoryOutcome.complete,
      status: status?.toString(),
      inquiryId: inquiryId,
    );
    _finish('Inquiry complete: $status ($inquiryId)');
  }

  void _canceled(String? inquiryId) {
    _record(HistoryOutcome.canceled, inquiryId: inquiryId);
    _finish('Inquiry canceled (${inquiryId ?? "no id"})');
  }

  void _error(Object? error) {
    // The message is not stored, in case it quotes a URL with a session token.
    _record(HistoryOutcome.error);
    _disposeInquiry();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Inquiry error: $error')));
  }

  void _finish(String message) {
    _disposeInquiry();
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((r) => r.isFirst);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
