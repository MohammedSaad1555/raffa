import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';

/// Five-tab bar with a glowing lime indicator, as in the brand mockups.
class AppShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const AppShell({super.key, required this.shell});

  static const _tabs = [
    (Icons.home_outlined, Icons.home_rounded, 'الرئيسية'),
    (Icons.calendar_today_outlined, Icons.calendar_today_rounded, 'الجدول'),
    (Icons.insights_outlined, Icons.insights_rounded, 'التقدم'),
    (Icons.restaurant_outlined, Icons.restaurant_rounded, 'التغذية'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'حسابي'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: shell,
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFF070907), border: Border(top: BorderSide(color: Color(0xFF161C16)))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(child: _item(i, _tabs[i], i == shell.currentIndex)),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _item(int i, (IconData, IconData, String) t, bool on) => Semantics(
    button: true,
    selected: on,
    label: t.$3,
    child: InkResponse(
      onTap: () {
        HapticFeedback.selectionClick();
        shell.goBranch(i, initialLocation: on);
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: on ? 28 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: RC.green,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
                boxShadow: on ? RC.glow(.8, 10) : null,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(on ? t.$2 : t.$1, color: on ? RC.green : const Color(0xFF6F7A6E), size: 24),
              const SizedBox(height: 3),
              Text(
                t.$3,
                style: TextStyle(fontSize: 11, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? RC.green : const Color(0xFF6F7A6E)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
