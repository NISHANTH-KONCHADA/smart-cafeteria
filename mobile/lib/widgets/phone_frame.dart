/// Realistic centered iPhone mockup wrapper for desktop/laptop web viewports.
///
/// Renders the full Flutter app inside a scaled iPhone-style frame (titanium
/// rim, matte bezel, side buttons, Dynamic Island status bar, home indicator)
/// when running on the web with a viewport width >= 600 px. On real phones
/// and narrow browser windows, renders [child] full-bleed with no chrome.
library;

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class PhoneFrame extends StatefulWidget {
  const PhoneFrame({super.key, required this.child});

  final Widget child;

  /// Breakpoint above which the centered iPhone mockup is displayed on web.
  static const double desktopBreakpoint = 600;

  @override
  State<PhoneFrame> createState() => _PhoneFrameState();
}

class _PhoneFrameState extends State<PhoneFrame> {
  late DateTime _now;
  Timer? _clockTimer;

  static const double _screenW = 390;
  static const double _screenH = 844;
  static const double _statusBarH = 48;
  static const double _homeBarH = 22;
  static const double _bezel = 11;
  static const double _rim = 3;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    if (kIsWeb) {
      _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  String get _timeString {
    final h = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final m = _now.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (!kIsWeb || mq.size.width < PhoneFrame.desktopBreakpoint) {
      return widget.child;
    }

    const innerAppHeight = _screenH - _statusBarH - _homeBarH;
    const outerW = _screenW + (_bezel + _rim) * 2;
    const outerH = _screenH + (_bezel + _rim) * 2;

    return ColoredBox(
      color: const Color(0xFFF3F3F5),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle studio backdrop glow
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 0.9,
                colors: [Color(0xFFFFFFFF), Color(0xFFECECEF)],
              ),
            ),
          ),

          // Centered scaled iPhone hardware frame
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: outerW + 8, // room for side hardware buttons
                      height: outerH,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Left-edge buttons (mute, vol up, vol down)
                          Positioned(
                            left: 0,
                            top: 152,
                            child: _sideButton(height: 30),
                          ),
                          Positioned(
                            left: 0,
                            top: 208,
                            child: _sideButton(height: 54),
                          ),
                          Positioned(
                            left: 0,
                            top: 274,
                            child: _sideButton(height: 54),
                          ),
                          // Right-edge button (power / side)
                          Positioned(
                            right: 0,
                            top: 230,
                            child: _sideButton(height: 78),
                          ),

                          // Titanium outer rim
                          Container(
                            width: outerW,
                            height: outerH,
                            padding: const EdgeInsets.all(_rim),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(59),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF525256),
                                  Color(0xFF1F1F22),
                                  Color(0xFF3A3A3E),
                                  Color(0xFF1B1B1D),
                                ],
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x38000000),
                                  blurRadius: 48,
                                  offset: Offset(0, 24),
                                  spreadRadius: -8,
                                ),
                                BoxShadow(
                                  color: Color(0x18000000),
                                  blurRadius: 14,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            // Matte black bezel
                            child: Container(
                              padding: const EdgeInsets.all(_bezel),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0A0A0C),
                                borderRadius: BorderRadius.circular(56),
                              ),
                              // Display glass
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(44),
                                child: Container(
                                  width: _screenW,
                                  height: _screenH,
                                  color: const Color(0xFFFFFFFF),
                                  child: Column(
                                    children: [
                                      _buildStatusBar(),
                                      Expanded(
                                        child: ClipRect(
                                          child: MediaQuery(
                                            data: mq.copyWith(
                                              size: const Size(
                                                _screenW,
                                                innerAppHeight,
                                              ),
                                              padding: EdgeInsets.zero,
                                              viewPadding: EdgeInsets.zero,
                                              viewInsets: EdgeInsets.zero,
                                            ),
                                            child: widget.child,
                                          ),
                                        ),
                                      ),
                                      _buildHomeIndicator(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: const Color(0xFF8B0037),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'SC',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Smart Cafeteria · Mobile Preview',
                          style: TextStyle(
                            color: Color(0xFF6B6B6B),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.1,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideButton({required double height}) {
    return Container(
      width: 4,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C30),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Container(
      height: _statusBarH,
      color: const Color(0xFFFFFFFF),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              _timeString,
              style: const TextStyle(
                color: Color(0xFF111111),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          // Dynamic Island
          Container(
            width: 112,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xFF000000),
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 10),
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF121826),
                border: Border.all(
                  color: const Color(0xFF22293B),
                  width: 1,
                ),
              ),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(
                  Icons.signal_cellular_alt,
                  size: 15,
                  color: Color(0xFF111111),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.wifi,
                  size: 15,
                  color: Color(0xFF111111),
                ),
                const SizedBox(width: 5),
                // Minimal iOS battery glyph
                Container(
                  width: 22,
                  height: 11,
                  padding: const EdgeInsets.all(1.5),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: const Color(0xFF111111),
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF111111),
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeIndicator() {
    return Container(
      height: _homeBarH,
      color: const Color(0xFFFFFFFF),
      alignment: Alignment.center,
      child: Container(
        width: 132,
        height: 4.5,
        decoration: BoxDecoration(
          color: const Color(0x45111111),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }
}
