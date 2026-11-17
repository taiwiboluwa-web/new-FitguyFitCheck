import 'package:flutter/material.dart';
import 'ara_avatar_stage_stub.dart'
    if (dart.library.html) 'ara_avatar_stage_web.dart' as platform;

/// Uses Ara 3D Gen's live character engine in the Flutter web experience.
/// Native builds retain a platform-safe fallback until a generated GLB is bundled.
class AraAvatarStage extends StatefulWidget {
  const AraAvatarStage({
    super.key,
    this.height = 440,
    this.outfit,
    this.modelMeasurements,
    this.modelPresentation,
    this.environment = 'studio',
    this.animation = 'idle',
    this.detail = 'low',
    this.outfitColor = '#60466b',
  });
  final double height;
  final String? outfit;
  final Map<String, double>? modelMeasurements;
  final String? modelPresentation;
  final String environment;
  final String animation;
  final String detail;
  final String outfitColor;

  @override
  State<AraAvatarStage> createState() => _AraAvatarStageState();
}

class _AraAvatarStageState extends State<AraAvatarStage> {
  @override
  void didUpdateWidget(covariant AraAvatarStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    platform.updateAraAvatarStage(
      outfit: widget.outfit,
      environment: widget.environment,
      animation: widget.animation,
      detail: widget.detail,
      outfitColor: widget.outfitColor,
      modelMeasurements: widget.modelMeasurements,
      modelPresentation: widget.modelPresentation,
    );
  }

  @override
  Widget build(BuildContext context) => platform.buildAraAvatarStage(
    widget.height,
    outfit: widget.outfit,
    modelMeasurements: widget.modelMeasurements,
    modelPresentation: widget.modelPresentation,
    environment: widget.environment,
    animation: widget.animation,
    detail: widget.detail,
    outfitColor: widget.outfitColor,
  );
}
