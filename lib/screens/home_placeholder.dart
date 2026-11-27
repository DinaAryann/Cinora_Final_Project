import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';

class HomePlaceholder extends StatelessWidget {
  const HomePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Home screen coming next')),
    );
  }
}