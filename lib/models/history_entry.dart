enum HistoryOutcome { complete, canceled, error }

enum InquiryMode { native, webview }

/// One finished inquiry run. Session tokens are deliberately not recorded.
class HistoryEntry {
  HistoryEntry({
    required this.outcome,
    required this.mode,
    required this.time,
    this.status,
    this.inquiryId,
    this.templateName,
    this.templateId,
  });

  final HistoryOutcome outcome;
  final InquiryMode mode;
  final DateTime time;
  final String? status;
  final String? inquiryId;
  final String? templateName;
  final String? templateId;

  Map<String, dynamic> toJson() => {
    'outcome': outcome.name,
    'mode': mode.name,
    'time': time.toIso8601String(),
    'status': status,
    'inquiryId': inquiryId,
    'templateName': templateName,
    'templateId': templateId,
  };

  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
    outcome: HistoryOutcome.values.byName(j['outcome'] as String),
    mode: InquiryMode.values.byName(j['mode'] as String),
    time: DateTime.parse(j['time'] as String),
    status: j['status'] as String?,
    inquiryId: j['inquiryId'] as String?,
    templateName: j['templateName'] as String?,
    templateId: j['templateId'] as String?,
  );
}
