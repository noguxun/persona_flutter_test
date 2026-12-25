import 'package:flutter/material.dart';

import '../models/template.dart';
import '../models/template_icons.dart';

/// White or black, whichever reads better on [background].
Color onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.dark
    ? Colors.white
    : Colors.black;

class TemplateAvatar extends StatelessWidget {
  const TemplateAvatar({super.key, required this.template, this.radius = 14});

  final InquiryTemplate template;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: template.color,
    child: Icon(
      templateIcons[template.icon] ?? templateIcons[defaultTemplateIcon],
      size: radius * 1.2,
      color: onColor(template.color),
    ),
  );
}
