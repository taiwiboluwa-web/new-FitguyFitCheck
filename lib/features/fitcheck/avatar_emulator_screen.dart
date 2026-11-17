import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'avatar_morph_3d_view.dart';

/// FitCheck's first avatar-emulator workspace.
///
/// This screen provides a live, measurement-driven silhouette preview. A
/// production 3D body twin requires a licensed GLB with the morph targets
/// documented in docs/avatar-emulator-model-contract.md.
class AvatarEmulatorScreen extends StatefulWidget {
  const AvatarEmulatorScreen({super.key});

  @override
  State<AvatarEmulatorScreen> createState() => _AvatarEmulatorScreenState();
}

class _AvatarEmulatorScreenState extends State<AvatarEmulatorScreen> {
  static const _ink = Color(0xFF211D25);
  static const _plum = Color(0xFF76518B);
  static const _tones = <Color>[
    Color(0xFFF1C9A9), Color(0xFFDCA783), Color(0xFFB97850),
    Color(0xFF8C5138), Color(0xFF573323),
  ];

  int _toneIndex = 2;
  double _height = 0.58;
  double _shoulders = 0.54;
  double _chest = 0.56;
  double _waist = 0.43;
  double _hips = 0.62;
  double _thighs = 0.58;\n  double _faceWidth = 0.50, _eyeSize = 0.52, _noseWidth = 0.48, _lipFullness = 0.45;\n  int _hairStyle = 0, _hairColorIndex = 0, _garmentColorIndex = 0;\n  double _garmentEase = 0.12, _garmentLength = 1.0, _garmentSleeve = 0.55;\n  static const _hairColors = <int>[0xFF211B1B, 0xFF4B2C20, 0xFF8A5737, 0xFFB58A55, 0xFFB8B5B2];\n  static const _garmentColors = <int>[0xFF76518B, 0xFF1E293B, 0xFFB97850, 0xFFE0B84E, 0xFFEEE8E1];
  bool _masculine = false;
  String _activeGroup = 'Proportions';

  @override
  Widget build(BuildContext context) {
    final tone = _tones[_toneIndex];
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F5),
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 34),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('FITCHECK / AVATAR LAB', style: TextStyle(fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w900, color: _plum)),
                            SizedBox(height: 8),
                            Text('Your digital twin.', style: TextStyle(fontSize: 29, height: 1.05, letterSpacing: -1.1, fontWeight: FontWeight.w900, color: _ink)),
                          ],
                        ),
                      ),
                      _GlassIconButton(icon: CupertinoIcons.arrow_counterclockwise, label: 'Reset avatar', onTap: _reset),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _avatarStage(tone),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(CupertinoIcons.info_circle, size: 15, color: _plum),
                      const SizedBox(width: 7),
                      Expanded(child: Text('${kIsWeb ? 'Live proportion preview • Web 2D fallback' : 'Live 3D body • Morph targets enabled'}', style: TextStyle(color: _ink.withValues(alpha: .58), fontSize: 10, fontWeight: FontWeight.w600))),
                      const Text('BETA', style: TextStyle(color: _plum, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('Avatar presentation'),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      _choice('Feminine', !_masculine, () => setState(() => _masculine = false)),
                      const SizedBox(width: 9),
                      _choice('Masculine', _masculine, () => setState(() => _masculine = true)),
                    ],
                  ),
                  const SizedBox(height: 23),
                  _sectionTitle('Skin tone'),
                  const SizedBox(height: 12),
                  Row(
                    children: List.generate(_tones.length, (index) {
                      final selected = index == _toneIndex;
                      return GestureDetector(
                        onTap: () => setState(() => _toneIndex = index),
                        child: Semantics(
                          button: true, selected: selected, label: 'Skin tone ${index + 1}',
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 43, height: 43,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: _tones[index], shape: BoxShape.circle,
                              border: Border.all(color: selected ? _plum : Colors.white, width: selected ? 3 : 1.5),
                              boxShadow: selected ? [BoxShadow(color: _plum.withValues(alpha: .18), blurRadius: 12)] : const [],
                            ),
                            child: selected ? const Icon(CupertinoIcons.checkmark, color: Colors.white, size: 17) : null,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 24),
                  _sectionTitle('Personalise your face'),
                  const SizedBox(height: 12),
                  _slider('Face width', _faceWidth, (v) => setState(() => _faceWidth = v)),
                  _slider('Eye size', _eyeSize, (v) => setState(() => _eyeSize = v)),
                  _slider('Nose width', _noseWidth, (v) => setState(() => _noseWidth = v)),
                  _slider('Lip fullness', _lipFullness, (v) => setState(() => _lipFullness = v)),
                  const SizedBox(height: 10),
                  const Text('Hair style', style: TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 12)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 7, children: List.generate(4, (i) {
                    const labels = ['Short', 'Long', 'Curly', 'Fade'];
                    return ChoiceChip(label: Text(labels[i]), selected: _hairStyle == i,
                      onSelected: (_) => setState(() => _hairStyle = i),
                      selectedColor: const Color(0xFFECE3EF), backgroundColor: Colors.white);
                  })),
                  const SizedBox(height: 10),
                  const Text('Hair colour', style: TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 12)),
                  const SizedBox(height: 8),
                  _swatches(_hairColors, _hairColorIndex, (i) => setState(() => _hairColorIndex = i)),
                  const SizedBox(height: 24),
                  _sectionTitle('Garment fitting studio'),
                  const SizedBox(height: 6),
                  Text('Adjust the 3D garment shell and inspect how ease changes around your avatar.', style: TextStyle(color: _ink.withValues(alpha: .62), fontSize: 11, height: 1.4)),
                  const SizedBox(height: 12),
                  _slider('Garment ease', _garmentEase, (v) => setState(() => _garmentEase = v), min: -.08, max: .32),
                  _slider('Garment length', _garmentLength, (v) => setState(() => _garmentLength = v), min: .65, max: 1.25),
                  _slider('Sleeve length', _garmentSleeve, (v) => setState(() => _garmentSleeve = v), min: .15, max: 1.0),
                  const Text('Garment colour', style: TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 12)),
                  const SizedBox(height: 8),
                  _swatches(_garmentColors, _garmentColorIndex, (i) => setState(() => _garmentColorIndex = i)),
                  const SizedBox(height: 24),
                  _sectionTitle('Shape controls'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: ['Proportions', 'Upper body', 'Lower body'].map((group) {
                      final selected = _activeGroup == group;
                      return ChoiceChip(
                        label: Text(group), selected: selected,
                        onSelected: (_) => setState(() => _activeGroup = group),
                        selectedColor: const Color(0xFFECE3EF),
                        backgroundColor: Colors.white,
                        side: BorderSide(color: selected ? _plum.withValues(alpha: .3) : const Color(0xFFE9E3DD)),
                        labelStyle: TextStyle(color: selected ? _plum : _ink.withValues(alpha: .7), fontWeight: FontWeight.w800, fontSize: 11),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  ..._visibleSliders(),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(color: const Color(0xFFF0EAF2), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white)),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(CupertinoIcons.cube_transparent, color: _plum, size: 19),
                        SizedBox(width: 10),
                        Expanded(child: Text(
                          'Your body controls drive named morph targets on the live 3D mesh in the mobile app. This procedural body is FitCheck’s first interactive 3D base; a production anatomical model and garment draping are the next upgrades.',
                          style: TextStyle(color: _ink, fontSize: 10, height: 1.5),
                        )),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: _reset,
                      icon: const Icon(CupertinoIcons.refresh, size: 17),
                      label: const Text('Reset proportions'),
                      style: OutlinedButton.styleFrom(foregroundColor: _ink, side: BorderSide(color: _ink.withValues(alpha: .18)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatarStage(Color tone) {
    return Container(
      height: 390,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF1EAF1), Color(0xFFF8F4EF), Color(0xFFECE4DE)]),
        border: Border.all(color: Colors.white, width: 1.4),
        boxShadow: [BoxShadow(color: const Color(0xFF392842).withValues(alpha: .09), blurRadius: 30, offset: const Offset(0, 15))],
      ),
      child: Stack(
        children: [
          Positioned(top: 17, left: 17, child: _glassTag('BODY PROFILE  /  LIVE')),
          Positioned(top: 17, right: 17, child: _glassTag('FRONT VIEW')),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 54, 26, 28),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: kIsWeb
                    ? CustomPaint(
                        key: ValueKey('$_toneIndex-$_masculine-$_shoulders-$_waist-$_hips'),
                        painter: _BodySilhouettePainter(skin: tone, heightFactor: _height, shoulders: _shoulders, chest: _chest, waist: _waist, hips: _hips, thighs: _thighs, masculine: _masculine),
                        child: const SizedBox.expand(),
                      )
                    : AvatarMorph3DView(
                        skinTone: tone,
                        shoulders: _shoulders,
                        chest: _chest,
                        waist: _waist,
                        hips: _hips,
                        thighs: _thighs,
                        height: _height,
                        masculine: _masculine,
                      ),
              ),
            ),
          ),
          Positioned(left: 16, bottom: 14, child: _glassTag('LIVE PROPORTIONS')),
          Positioned(right: 16, bottom: 14, child: Text('${(145 + _height * 65).round()} cm · ESTIMATE', style: const TextStyle(color: Color(0xFF685B6C), fontSize: 9, letterSpacing: .8, fontWeight: FontWeight.w900))),
        ],
      ),
    );
  }

  List<Widget> _visibleSliders() {
    final items = switch (_activeGroup) {
      'Upper body' => [
          _slider('Shoulder width', _shoulders, (v) => setState(() => _shoulders = v)),
          _slider('Chest / bust', _chest, (v) => setState(() => _chest = v)),
        ],
      'Lower body' => [
          _slider('Hip width', _hips, (v) => setState(() => _hips = v)),
          _slider('Thigh volume', _thighs, (v) => setState(() => _thighs = v)),
        ],
      _ => [
          _slider('Overall height', _height, (v) => setState(() => _height = v)),
          _slider('Shoulder width', _shoulders, (v) => setState(() => _shoulders = v)),
          _slider('Waist', _waist, (v) => setState(() => _waist = v)),
          _slider('Hip width', _hips, (v) => setState(() => _hips = v)),
        ],
    };
    return items;
  }

  Widget _slider(String label, double value, ValueChanged<double> onChanged, {double min = .2, double max = .9}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 7),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .88), borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFECE6E0))),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w800))),
              Text('${(value * 100).round()}%', style: const TextStyle(color: _plum, fontSize: 11, fontWeight: FontWeight.w900)),
            ],
          ),
          Slider(value: value.clamp(min, max).toDouble(), min: min, max: max, onChanged: onChanged, activeColor: _plum, inactiveColor: const Color(0xFFEAE3EC)),
        ],
      ),
    );
  }

  Widget _swatches(List<int> colors, int selected, ValueChanged<int> onSelect) {
    return Wrap(spacing: 11, children: List.generate(colors.length, (i) => GestureDetector(
      onTap: () => onSelect(i),
      child: Container(width: 34, height: 34, decoration: BoxDecoration(
        color: Color(colors[i]), shape: BoxShape.circle,
        border: Border.all(color: selected == i ? _plum : Colors.white, width: selected == i ? 3 : 1.5),
      ), child: selected == i ? const Icon(Icons.check, color: Colors.white, size: 15) : null),
    )));
  }

  Widget _choice(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(15),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(color: selected ? const Color(0xFFECE3EF) : Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: selected ? _plum.withValues(alpha: .35) : const Color(0xFFE9E3DD))),
          child: Center(child: Text(label, style: TextStyle(color: selected ? _plum : _ink, fontWeight: FontWeight.w800, fontSize: 12))),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title, style: const TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -.3));

  Widget _glassTag(String label) => ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .68), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withValues(alpha: .9))),
            child: Text(label, style: const TextStyle(color: _plum, fontSize: 8, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
          ),
        ),
      );

  void _reset() {
    setState(() {
      _toneIndex = 2;
      _height = .58;
      _shoulders = .54;
      _chest = .56;
      _waist = .43;
      _hips = .62;
      _thighs = .58;
      _masculine = false;
      _activeGroup = 'Proportions';
    });
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: Material(
          color: Colors.white.withValues(alpha: .8),
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap, customBorder: const CircleBorder(),
            child: SizedBox(width: 44, height: 44, child: Icon(icon, color: const Color(0xFF76518B), size: 19)),
          ),
        ),
      );
}

class _BodySilhouettePainter extends CustomPainter {
  const _BodySilhouettePainter({
    required this.skin, required this.heightFactor, required this.shoulders, required this.chest,
    required this.waist, required this.hips, required this.thighs,
    required this.masculine,
  });

  final Color skin;
  final double heightFactor;
  final double shoulders, chest, waist, hips, thighs;
  final bool masculine;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 300;
    canvas.save();
    final verticalScale = (size.height / 520) * (.82 + heightFactor * .32);
    canvas.translate(size.width / 2 - 150 * unit, size.height - 520 * verticalScale);
    canvas.scale(unit, verticalScale);

    final shoulderW = (masculine ? 72 : 65) + shoulders * 38;
    final chestW = (masculine ? 66 : 62) + chest * 34;
    final waistW = 39 + waist * 35;
    final hipW = 52 + hips * 38;
    final thighW = 22 + thighs * 22;
    final fill = Paint()..color = skin;
    final shadow = Paint()
      ..color = const Color(0xFF5C4561).withValues(alpha: .12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13);
    final highlight = Paint()
      ..color = Colors.white.withValues(alpha: .24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final body = Path()
      ..moveTo(135, 90)
      ..lineTo(133, 115)
      ..cubicTo(150 - shoulderW * .48, 119, 150 - shoulderW * .55, 130, 150 - shoulderW * .5, 150)
      ..cubicTo(150 - chestW * .52, 165, 150 - chestW * .52, 185, 150 - waistW * .48, 235)
      ..cubicTo(150 - waistW * .48, 252, 150 - hipW * .48, 270, 150 - hipW * .5, 292)
      ..cubicTo(150 - hipW * .52, 318, 150 - thighW * .9, 338, 150 - thighW, 370)
      ..lineTo(150 - thighW * .9, 477)
      ..lineTo(150 - thighW * .18, 477)
      ..lineTo(150, 365)
      ..lineTo(150 + thighW * .18, 477)
      ..lineTo(150 + thighW * .9, 477)
      ..lineTo(150 + thighW, 370)
      ..cubicTo(150 + thighW * .9, 338, 150 + hipW * .52, 318, 150 + hipW * .5, 292)
      ..cubicTo(150 + hipW * .48, 270, 150 + waistW * .48, 252, 150 + waistW * .48, 235)
      ..cubicTo(150 + chestW * .52, 185, 150 + chestW * .52, 165, 150 + chestW * .5, 150)
      ..cubicTo(150 + shoulderW * .55, 130, 150 + shoulderW * .48, 119, 167, 115)
      ..lineTo(165, 90)
      ..close();

    final arms = Path()
      ..moveTo(150 - shoulderW * .47, 130)
      ..cubicTo(150 - shoulderW * .85, 142, 150 - shoulderW * .95, 184, 150 - shoulderW * .8, 225)
      ..lineTo(150 - shoulderW * .68, 284)
      ..lineTo(150 - shoulderW * .48, 282)
      ..lineTo(150 - shoulderW * .52, 222)
      ..cubicTo(150 - shoulderW * .55, 185, 150 - shoulderW * .36, 157, 150 - shoulderW * .25, 151)
      ..close()
      ..moveTo(150 + shoulderW * .47, 130)
      ..cubicTo(150 + shoulderW * .85, 142, 150 + shoulderW * .95, 184, 150 + shoulderW * .8, 225)
      ..lineTo(150 + shoulderW * .68, 284)
      ..lineTo(150 + shoulderW * .48, 282)
      ..lineTo(150 + shoulderW * .52, 222)
      ..cubicTo(150 + shoulderW * .55, 185, 150 + shoulderW * .36, 157, 150 + shoulderW * .25, 151)
      ..close();

    canvas.drawOval(Rect.fromLTWH(150 - hipW, 470, hipW * 2, 30), shadow);
    canvas.drawPath(arms, fill);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(150, 103), width: 31, height: 30), const Radius.circular(9)), fill);
    canvas.drawPath(body, fill);
    canvas.drawOval(Rect.fromCenter(center: const Offset(150, 55), width: 43, height: 56), fill);
    canvas.drawPath(
      Path()
        ..moveTo(150 - shoulderW * .35, 145)
        ..cubicTo(150 - chestW * .2, 165, 150 - waistW * .2, 210, 150 - waistW * .12, 239),
      highlight,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BodySilhouettePainter oldDelegate) =>
      skin != oldDelegate.skin || heightFactor != oldDelegate.heightFactor || shoulders != oldDelegate.shoulders ||
      chest != oldDelegate.chest || waist != oldDelegate.waist ||
      hips != oldDelegate.hips || thighs != oldDelegate.thighs ||
      masculine != oldDelegate.masculine;
}
