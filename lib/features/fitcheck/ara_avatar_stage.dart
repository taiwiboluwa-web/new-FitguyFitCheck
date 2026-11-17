import 'package:flutter/material.dart';
import 'ara_avatar_stage_stub.dart'
    if (dart.library.html) 'ara_avatar_stage_web.dart' as platform;

/// Uses Ara 3D Gen's live character engine in the Flutter web experience.
/// Native builds retain a platform-safe fallback until a generated GLB is bundled.
class AraAvatarStage extends StatelessWidget {
  const AraAvatarStage({super.key, this.height = 440, this.outfit});
  final double height;
  final String? outfit;

  @override
  Widget build(BuildContext context) => platform.buildAraAvatarStage(height, outfit: outfit);
}
