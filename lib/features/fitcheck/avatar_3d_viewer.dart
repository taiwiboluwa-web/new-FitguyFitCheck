import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

/// Interactive GLB avatar stage. Supply a licensed, rigged FitCheck body model
/// at build time with --dart-define=FITCHECK_AVATAR_MODEL_URL=https://...
class Avatar3DViewer extends StatefulWidget {
  const Avatar3DViewer({super.key, this.modelUrl});
  final String? modelUrl;
  @override
  State<Avatar3DViewer> createState() => _Avatar3DViewerState();
}

class _Avatar3DViewerState extends State<Avatar3DViewer> {
  static const _modelUrl = String.fromEnvironment(
    'FITCHECK_AVATAR_MODEL_URL',
    defaultValue:
        'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CesiumMan/glTF-Binary/CesiumMan.glb',
  );

  // Orbit presets: full 360-degree horizontal orbit remains available by drag.
  static const _angles = <String, String>{
    'Front': '0deg 75deg 2.6m',
    'Side': '90deg 75deg 2.6m',
    'Back': '180deg 75deg 2.6m',
    'Other side': '270deg 75deg 2.6m',
  };
  String _view = 'Front';
  bool _autoRotate = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 440,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE9E1EB), Color(0xFFF7F1EB), Color(0xFFE8DFD8)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: .9)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF24152B).withValues(alpha: .08),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ModelViewer(
              src: widget.modelUrl ?? _modelUrl,
              alt: 'Interactive FitCheck full-body 3D avatar',
              cameraControls: true,
              autoRotate: _autoRotate,
              autoRotateDelay: 1200,
              cameraOrbit: _angles[_view],
              backgroundColor: const Color(0xFFEDE6EB),
              disableZoom: false,
              ar: false,
            ),
          ),
          Positioned(
            top: 15,
            left: 15,
            child: _FrostedTag(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.view_in_ar_rounded, size: 15, color: Color(0xFF4B2868)),
                  SizedBox(width: 7),
                  Text(
                    '3D BODY STUDIO',
                    style: TextStyle(
                      color: Color(0xFF4B2868),
                      fontSize: 9,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 15,
            right: 15,
            child: _FrostedTag(
              child: InkWell(
                onTap: () => setState(() => _autoRotate = !_autoRotate),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _autoRotate ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 15,
                      color: const Color(0xFF4B2868),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _autoRotate ? 'PAUSE' : 'AUTO ROTATE',
                      style: const TextStyle(
                        color: Color(0xFF4B2868),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .72),
                    border: Border.all(color: Colors.white.withValues(alpha: .9)),
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Row(
                    children: _angles.keys.map((angle) {
                      final selected = _view == angle;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() {
                              _view = angle;
                              _autoRotate = false;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFF4B2868)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                angle,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: selected ? Colors.white : const Color(0xFF4B2868),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            bottom: 77,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Text(
                'DRAG TO ROTATE 360°  •  PINCH TO ZOOM',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF665A68),
                  fontSize: 8,
                  letterSpacing: 1.15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FrostedTag extends StatelessWidget {
  const _FrostedTag({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 13, sigmaY: 13),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .76),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.white.withValues(alpha: .95)),
            ),
            child: child,
          ),
        ),
      );
}
