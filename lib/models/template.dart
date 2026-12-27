import 'package:flutter/material.dart';

import 'template_icons.dart';

enum TemplateEnv { production, sandbox }

enum TemplateIdType { template, templateVersion }

final templatePalette = <Color>[
  ...Colors.primaries,
  ...Colors.accents,
  Colors.blueGrey.shade900,
  Colors.black,
];

/// Returns the id type for a Persona id, or null if the prefix is invalid.
TemplateIdType? detectIdType(String id) {
  final v = id.trim();
  if (v.startsWith('itmplv_') && v.length > 7) {
    return TemplateIdType.templateVersion;
  }
  if (v.startsWith('itmpl_') && v.length > 6) return TemplateIdType.template;
  return null;
}

/// Empty, or an absolute URI with a scheme.
bool isValidRedirectUrl(String url) {
  final v = url.trim();
  if (v.isEmpty) return true;
  final uri = Uri.tryParse(v);
  return uri != null &&
      uri.hasScheme &&
      (uri.host.isNotEmpty || uri.path.isNotEmpty);
}

class InquiryTemplate {
  InquiryTemplate({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.environment,
    this.icon = defaultTemplateIcon,
    this.webview = false,
    this.redirectUrl = '',
  });

  final String id;
  final String name;
  final int colorValue;
  final TemplateEnv environment;
  final String icon;

  /// Launch the hosted flow in a WebView instead of the native SDK.
  final bool webview;

  /// Where the hosted flow redirects when done; empty for Persona's default.
  final String redirectUrl;

  InquiryTemplate copyWith({
    TemplateEnv? environment,
    bool? webview,
    String? redirectUrl,
  }) => InquiryTemplate(
    id: id,
    name: name,
    colorValue: colorValue,
    environment: environment ?? this.environment,
    icon: icon,
    webview: webview ?? this.webview,
    redirectUrl: redirectUrl ?? this.redirectUrl,
  );

  Color get color => Color(colorValue);
  TemplateIdType get idType => detectIdType(id) ?? TemplateIdType.template;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'color': colorValue,
    'environment': environment.name,
    'icon': icon,
    'webview': webview,
    'redirectUrl': redirectUrl,
  };

  factory InquiryTemplate.fromJson(Map<String, dynamic> j) => InquiryTemplate(
    id: j['id'] as String,
    name: j['name'] as String,
    colorValue: j['color'] as int,
    environment: TemplateEnv.values.firstWhere(
      (e) => e.name == j['environment'],
      orElse: () => TemplateEnv.sandbox,
    ),
    icon: j['icon'] as String? ?? defaultTemplateIcon,
    webview: j['webview'] as bool? ?? false,
    redirectUrl: j['redirectUrl'] as String? ?? '',
  );
}
