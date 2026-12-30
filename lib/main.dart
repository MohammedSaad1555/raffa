import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // In release builds Flutter shows a blank grey box when a screen crashes. Show a readable
  // message with the technical detail instead, so a screenshot is enough to fix it.
  ErrorWidget.builder = (details) => Material(
    color: const Color(0xFF050605),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('صار خطأ في هذي الشاشة 😕', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                const Text('صوّر الشاشة وأرسلها لـ Claude عشان يصلّحه.', style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 16),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text('${details.exception}\n\n${details.stack.toString().split('\n').take(8).join('\n')}',
                      style: const TextStyle(color: Color(0xFF94E04C), fontSize: 11)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  final overrides = await bootstrap();
  runApp(ProviderScope(overrides: overrides, child: const RaffaApp()));
}
