import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';

TextDirection dirFor(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s)
    ? TextDirection.rtl
    : TextDirection.ltr;

/// Lays its child out left-to-right for English text and right-to-left for
/// Kurdish/Arabic text, whatever the app language is.
class AutoDir extends StatelessWidget {
  final String sample;
  final Widget child;
  const AutoDir({super.key, required this.sample, required this.child});

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: dirFor(sample), child: child);
}