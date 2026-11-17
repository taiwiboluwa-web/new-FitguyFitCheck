import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../home/home_screen.dart';
import '../customer/tailor_directory_screen.dart';
import '../customer/fit_profile_screen.dart';
import 'fitcheck_screens.dart' show AvatarBuilderScreen, VirtualTryOnScreen;

/// Floating liquid-glass navigation for the five primary FitCheck destinations.
class FitCheckShell extends StatefulWidget {
  const FitCheckShell({super.key});

  @override
  State<FitCheckShell> createState() => _FitCheckShellState();
}

class _FitCheckShellState extends State<FitCheckShell> {
  int _selectedIndex = 0;

  static const _pages = <Widget>[
    HomeScreen(),
    AvatarBuilderScreen(),
    VirtualTryOnScreen(),
    TailorDirectoryScreen(),
    FitProfileScreen(),
  ];

  static const _destinations = <_FitDestination>[
    _FitDestination('Discover', CupertinoIcons.house_fill),
    _FitDestination('Avatar', CupertinoIcons.person_crop_circle),
    _FitDestination('Try-on', CupertinoIcons.camera_viewfinder),
    _FitDestination('Tailors', CupertinoIcons.scissors),
    _FitDestination('Fit', CupertinoIcons.ruler),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: _LiquidGlassNavigationBar(
          destinations: _destinations,
          selectedIndex: _selectedIndex,
          onSelected: (index) => setState(() => _selectedIndex = index),
        ),
      ),
    );
  }
}

class _FitDestination {
  const _FitDestination(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _LiquidGlassNavigationBar extends StatelessWidget {
  const _LiquidGlassNavigationBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<_FitDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _ink = Color(0xFF211D25);
  static const _plum = Color(0xFF76518B);
  static const _gold = Color(0xFFC8A96A);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          height: 82,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: .84),
                const Color(0xFFF8F3F8).withValues(alpha: .72),
                Colors.white.withValues(alpha: .78),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: .94),
              width: 1.15,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF34243D).withValues(alpha: .13),
                blurRadius: 34,
                spreadRadius: -8,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: .72),
                blurRadius: 1,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Soft top-edge reflection gives the glass a real light source.
              Positioned(
                top: 0,
                left: 28,
                right: 28,
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0),
                        Colors.white,
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: List.generate(destinations.length, (index) {
                  final destination = destinations[index];
                  final selected = selectedIndex == index;

                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected,
                      label: destination.label,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onSelected(index),
                          splashColor: _plum.withValues(alpha: .08),
                          highlightColor: Colors.transparent,
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 420),
                              curve: Curves.easeOutCubic,
                              padding: EdgeInsets.symmetric(
                                horizontal: selected ? 13 : 8,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: selected
                                    ? LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Colors.white.withValues(alpha: .98),
                                          const Color(0xFFF0E8F2)
                                              .withValues(alpha: .92),
                                        ],
                                      )
                                    : null,
                                border: selected
                                    ? Border.all(
                                        color: Colors.white.withValues(alpha: .95),
                                      )
                                    : null,
                                boxShadow: selected
                                    ? [
                                        BoxShadow(
                                          color: _plum.withValues(alpha: .13),
                                          blurRadius: 18,
                                          spreadRadius: -4,
                                          offset: const Offset(0, 5),
                                        ),
                                        BoxShadow(
                                          color: Colors.white.withValues(alpha: .9),
                                          blurRadius: 5,
                                          offset: const Offset(0, -2),
                                        ),
                                      ]
                                    : const [],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedScale(
                                    scale: selected ? 1.08 : 1,
                                    duration: const Duration(milliseconds: 360),
                                    curve: Curves.easeOutBack,
                                    child: Icon(
                                      destination.icon,
                                      size: selected ? 23 : 22,
                                      color: selected ? _plum : _ink.withValues(alpha: .68),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 260),
                                    curve: Curves.easeOut,
                                    style: TextStyle(
                                      fontSize: selected ? 10.5 : 10,
                                      height: 1,
                                      letterSpacing: selected ? .05 : 0,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: selected
                                          ? _plum
                                          : _ink.withValues(alpha: .58),
                                    ),
                                    child: Text(destination.label),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
