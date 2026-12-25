import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/template.dart';

class TemplateStore {
  static const _key = 'inquiry_templates';

  Future<List<InquiryTemplate>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => InquiryTemplate.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(List<InquiryTemplate> templates) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(templates.map((t) => t.toJson()).toList()),
    );
  }
}
