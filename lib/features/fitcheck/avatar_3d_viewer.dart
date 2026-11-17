import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'ara_avatar_stage.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

/// Interactive GLB avatar stage. Supply a licensed, rigged FitCheck body model
/// at build time with --dart-define=FITCHECK_AVATAR_MODEL_URL=https://...
class Avatar3DViewer extends StatefulWidget {
  const Avatar3DViewer({
    super.key,
    this.modelUrl,
    this.outfit,
    this.height = 440,
    this.modelMeasurements,
    this.modelPresentation,
    this.environment = 'studio',
    this.animation = 'idle',
    this.detail = 'low',
    this.outfitColor = '#60466b',
  });
  final String? modelUrl;
  final String? outfit;
  final double height;
  final Map<String, double>? modelMeasurements;
  final String? modelPresentation;
  final String environment;
  final String animation;
  final String detail;
  final String outfitColor;
  @override
  State<Avatar3DViewer> createState() => _Avatar3DViewerState();
}

class _Avatar3DViewerState extends State<Avatar3DViewer> {
  static const _modelUrl = String.fromEnvironment(
    'FITCHECK_AVATAR_MODEL_URL',
    defaultValue: '',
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


  Widget _buildUnconfiguredStudio() => Container(
    height: widget.height,
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(23),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF30213A), Color(0xFF19131F), Color(0xFF45334A)],
      ),
      border: Border.all(color: Colors.white.withValues(alpha: .18)),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: 55,
          child: Container(
            width: 230,
            height: 230,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  const Color(0xFFD8B98A).withValues(alpha: .22),
                  const Color(0xFFD8B98A).withValues(alpha: .015),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 70,
          child: Container(
            width: 185,
            height: 255,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: const Color(0xFFD8B98A).withValues(alpha: .2)),
            ),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .08),
                border: Border.all(color: const Color(0xFFD8B98A).withValues(alpha: .5)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD8B98A).withValues(alpha: .12),
                    blurRadius: 34,
                    spreadRadius: 6,
                  ),
                ],
              ),
              child: const Icon(Icons.view_in_ar_rounded, color: Color(0xFFE6D5B7), size: 34),
            ),
            const SizedBox(height: 17),
            const Text(
              'YOUR MODEL BELONGS HERE',
              style: TextStyle(
                color: Color(0xFFE6D5B7),
                fontSize: 10,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Connect the licensed FitCheck human model\nto activate your live 3D fitting twin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: .7),
                fontSize: 11,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 17),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withValues(alpha: .16)),
              ),
              child: const Text(
                'NO GENERIC PLACEHOLDER MODEL',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        Positioned(
          bottom: 16,
          left: 0,
          right: 0,
          child: Text(
            '360° VIEW  •  BODY MORPHING  •  REAL-TIME FIT',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: .42),
              fontSize: 8,
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return AraAvatarStage(height: widget.height, outfit: widget.outfit, modelMeasurements: widget.modelMeasurements, modelPresentation: widget.modelPresentation, environment: widget.environment, animation: widget.animation, detail: widget.detail, outfitColor: widget.outfitColor);
    final source = widget.modelUrl ?? _modelUrl;
    if (source.trim().isEmpty) return _buildUnconfiguredStudio();
    return Container(
      height: widget.height,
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
              src: source,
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
