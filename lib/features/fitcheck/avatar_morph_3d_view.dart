import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Three.js-powered procedural body twin with live named morph targets.
class AvatarMorph3DView extends StatefulWidget {
  const AvatarMorph3DView({
    super.key, required this.skinTone, required this.shoulders,
    required this.chest, required this.waist, required this.hips,
    required this.thighs, required this.height, required this.masculine,\n    required this.faceWidth, required this.eyeSize, required this.noseWidth,\n    required this.lipFullness, required this.hairStyle, required this.hairColor,\n    required this.garmentEase, required this.garmentLength, required this.garmentSleeve, required this.garmentColor,
  });
  final Color skinTone;
  final double shoulders, chest, waist, hips, thighs, height;
  final bool masculine;\n  final double faceWidth, eyeSize, noseWidth, lipFullness;\n  final int hairStyle;\n  final int hairColor;\n  final double garmentEase, garmentLength, garmentSleeve;\n  final int garmentColor;

  @override
  State<AvatarMorph3DView> createState() => _AvatarMorph3DViewState();
}

class _AvatarMorph3DViewState extends State<AvatarMorph3DView> {
  WebViewController? _controller;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) _initialise();
  }

  Future<void> _initialise() async {
    try {
      final html = await rootBundle.loadString('assets/avatar/avatar_emulator.html');
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000))
        ..setNavigationDelegate(NavigationDelegate(
          onPageFinished: (_) {
            _ready = true;
            _applyProfile();
          },
          onWebResourceError: (_) {
            if (mounted) setState(() => _failed = true);
          },
        ));
      await controller.loadHtmlString(html, baseUrl: 'https://fitcheck.local/');
      if (!mounted) return;
      setState(() => _controller = controller);
      if (_ready) _applyProfile();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void didUpdateWidget(covariant AvatarMorph3DView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_ready) _applyProfile();
  }

  void _applyProfile() {
    final c = _controller;
    if (!_ready || c == null) return;
    final tone = widget.skinTone.value.toRadixString(16).padLeft(8, '0').substring(2);
    final masculine = widget.masculine;
    c.runJavaScript("""
      if (window.fitcheckAvatar?.ready) {
        window.fitcheckAvatar.setTone('0x$tone');
        window.fitcheckAvatar.setMorph('shoulder_width', ${widget.shoulders});
        window.fitcheckAvatar.setMorph('chest_bust_volume', ${widget.chest});
        window.fitcheckAvatar.setMorph('waist_width', ${widget.waist});
        window.fitcheckAvatar.setMorph('hip_width', ${widget.hips});
        window.fitcheckAvatar.setMorph('thigh_volume', ${widget.thighs});
        window.fitcheckAvatar.setMorph('body_height', ${widget.height});
        window.fitcheckAvatar.setShape('body_height', ${widget.height});
        window.fitcheckAvatar.setShape('thigh_volume', ${widget.thighs});
        window.fitcheckAvatar.setShape('arm_volume', ${masculine ? 0.62 : 0.48});\n        window.fitcheckAvatar.setFace('face_width', ${widget.faceWidth});\n        window.fitcheckAvatar.setFace('eye_size', ${widget.eyeSize});\n        window.fitcheckAvatar.setFace('nose_width', ${widget.noseWidth});\n        window.fitcheckAvatar.setFace('lip_fullness', ${widget.lipFullness});\n        window.fitcheckAvatar.setFace('hair_style', ${widget.hairStyle});\n        window.fitcheckAvatar.setFace('hair_color', ${widget.hairColor});\n        window.fitcheckAvatar.setGarment('ease', ${widget.garmentEase});\n        window.fitcheckAvatar.setGarment('length', ${widget.garmentLength});\n        window.fitcheckAvatar.setGarment('sleeve', ${widget.garmentSleeve});\n        window.fitcheckAvatar.setGarment('color', ${widget.garmentColor});
      }
    """);
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return const Center(child: Text('The interactive 3D avatar is available in the FitCheck mobile app.'));
    }
    if (_failed) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(24),
        child: Text('The 3D body studio could not start. Check your connection and reopen Avatar Lab.', textAlign: TextAlign.center),
      ));
    }
    final controller = _controller;
    if (controller == null) return const Center(child: CircularProgressIndicator(color: Color(0xFF76518B)));
    return ClipRRect(borderRadius: BorderRadius.circular(26), child: WebViewWidget(controller: controller));
  }
}
