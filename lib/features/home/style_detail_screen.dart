import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../models/style_model.dart';
import '../fitcheck/avatar_3d_viewer.dart';

const _ink = AppConstants.primaryText;
const _plum = AppConstants.primary;
const _muted = AppConstants.muted;

class StyleDetailScreen extends StatelessWidget {
  const StyleDetailScreen({super.key, required this.style});
  final StyleModel style;

  String get _outfitPreset {
    final words = '${style.name} ${style.category}'.toLowerCase();
    if (words.contains('wedding') || words.contains('bridal')) return 'set_wedding_gown';
    if (words.contains('aso-ebi') || words.contains('aso ebi') || words.contains('lace')) return 'set_aso_ebi';
    if (words.contains('ankara') || words.contains('native') || words.contains('traditional')) return 'set_ankara_peplum';
    if (words.contains('gown') || words.contains('dress')) return 'set_ankara_gown';
    if (words.contains('thobe') || words.contains('kaftan')) return 'set_thobe';
    if (words.contains('suit') || words.contains('corporate') || words.contains('office')) return 'set_pantsuit';
    if (words.contains('men') || words.contains('male')) return 'set_suit_tie';
    return 'set_street_tee_jeans';
  }

  String get _price {
    final value = style.startingPrice.toStringAsFixed(0);
    return '₦' + value.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppConstants.background,
    appBar: AppBar(
      backgroundColor: const Color(0xFF100B18),
      foregroundColor: _ink,
      elevation: 0,
      title: const Text('Style details', style: TextStyle(fontWeight: FontWeight.w900)),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: AspectRatio(
            aspectRatio: .82,
            child: style.imageUrl.isEmpty
                ? const ColoredBox(color: Color(0xFF33253D), child: Icon(Icons.checkroom_rounded, size: 70, color: _plum))
                : CachedNetworkImage(
                    imageUrl: style.imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFF33253D), child: Icon(Icons.checkroom_rounded, size: 70, color: _plum)),
                  ),
          ),
        ),
        const SizedBox(height: 18),
        Text(style.category.toUpperCase(), style: const TextStyle(color: _plum, fontSize: 9, letterSpacing: 1.6, fontWeight: FontWeight.w900)),
        const SizedBox(height: 7),
        Text(style.name, style: const TextStyle(color: _ink, fontSize: 25, height: 1.1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(style.description.isEmpty ? 'A design from the FitCheck style collection.' : style.description, style: const TextStyle(color: _muted, fontSize: 12, height: 1.55)),
        const SizedBox(height: 12),
        Text('Starting estimate  $_price', style: const TextStyle(color: _plum, fontSize: 16, fontWeight: FontWeight.w900)),
        if (style.sizeMeasurements.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text('GARMENT SIZE SPECIFICATION  ·  ${style.sizeLabel.isEmpty ? "CUSTOM SIZE" : style.sizeLabel.toUpperCase()}', style: const TextStyle(color: _ink, fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF403249))),
            child: Wrap(
              spacing: 18, runSpacing: 12,
              children: style.sizeMeasurements.entries.map((entry) => SizedBox(
                width: 112,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(entry.key.replaceAll(RegExp(r'([A-Z])'), r' $1').toUpperCase(), style: const TextStyle(color: _muted, fontSize: 9, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text('${entry.value.toStringAsFixed(1)} ${style.sizeUnit}', style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w900)),
                ]),
              )).toList(),
            ),
          ),
        ],
        if (style.availableFabrics.isNotEmpty) ...[
          const SizedBox(height: 17),
          const Text('FABRIC OPTIONS', style: TextStyle(color: _ink, fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          Wrap(spacing: 7, runSpacing: 7, children: style.availableFabrics.map((v) => Chip(label: Text(v))).toList()),
        ],
        if (style.availableColors.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('AVAILABLE COLOURS', style: TextStyle(color: _ink, fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          Wrap(spacing: 7, runSpacing: 7, children: style.availableColors.map((v) => Chip(label: Text(v))).toList()),
        ],
        const SizedBox(height: 22),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => StyleTryOnScreen(style: style, outfit: _outfitPreset))),
            icon: const Icon(Icons.view_in_ar_rounded),
            label: const Text('Try this style on my twin', style: TextStyle(fontWeight: FontWeight.w900)),
            style: FilledButton.styleFrom(backgroundColor: _ink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'The current preview selects the closest available Ara 3D outfit preset. It is a style approximation, not an exact reconstruction of this tailor sample or a verified fabric simulation.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 10, height: 1.5),
        ),
      ],
    ),
  );
}

class StyleTryOnScreen extends StatefulWidget {
  const StyleTryOnScreen({super.key, required this.style, required this.outfit});
  final StyleModel style;
  final String outfit;
  @override
  State<StyleTryOnScreen> createState() => _StyleTryOnScreenState();
}

class _StyleTryOnScreenState extends State<StyleTryOnScreen> {
  String _environment = 'studio';
  String _pose = 'idle';
  String _quality = 'low';
  String _garmentColor = '#60466b';

  static const _scenes = <(String, String, IconData)>[
    ('studio', 'Studio', Icons.view_in_ar_rounded),
    ('runway', 'Runway', Icons.directions_walk_rounded),
    ('walkway', 'Walkway', Icons.route_rounded),
    ('mall', 'Fashion mall', Icons.storefront_rounded),
    ('garden', 'Garden', Icons.park_rounded),
    ('rooftop', 'Rooftop', Icons.location_city_rounded),
    ('gallery', 'Gallery', Icons.museum_rounded),
  ];
  static const _poses = <(String, String)>[
    ('idle', 'Natural'), ('walk', 'Runway walk'), ('wave', 'Wave'), ('cheer', 'Pose'),
  ];
  static const _colors = <String>['#60466b', '#171717', '#f0e5d2', '#8c2438', '#254b45', '#b88b35', '#315a8a'];

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF100B18),
    appBar: AppBar(
      backgroundColor: const Color(0xFF100B18),
      foregroundColor: _ink,
      elevation: 0,
      title: const Text('Try-on studio', style: TextStyle(fontWeight: FontWeight.w900)),
      actions: [
        IconButton(
          tooltip: 'Reset studio',
          onPressed: () => setState(() { _environment = 'studio'; _pose = 'idle'; _quality = 'low'; _garmentColor = '#60466b'; }),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
    body: LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 900;
      final stage = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _selectedLookCard(),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(color: const Color(0xFFF7F0E6), borderRadius: BorderRadius.circular(25)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
              child: Row(children: [
                const Expanded(child: Text('YOUR DIGITAL TWIN', style: TextStyle(color: Color(0xFF4A3A2B), fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w900))),
                Text(_scenes.firstWhere((s) => s.$1 == _environment).$2.toUpperCase(), style: const TextStyle(color: Color(0xFF4A3A2B), fontSize: 8, fontWeight: FontWeight.w800)),
              ]),
            ),
            _personalisedViewer(wide),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 2, 12, 12),
              child: Text('Drag to rotate · Pinch to zoom · Your saved twin settings are reused automatically', style: TextStyle(color: Colors.white70, fontSize: 9)),
            ),
          ]),
        ),
      ]);
      final controls = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _controlPanel(
          title: '01 / CHOOSE YOUR ENVIRONMENT',
          subtitle: 'Set the scene for your look.',
          child: Wrap(
            spacing: 8, runSpacing: 8,
            children: _scenes.map((scene) => ChoiceChip(
              avatar: Icon(scene.$3, size: 15, color: _environment == scene.$1 ? Colors.white : _plum),
              label: Text(scene.$2),
              selected: _environment == scene.$1,
              onSelected: (_) => setState(() => _environment = scene.$1),
              selectedColor: _plum,
              backgroundColor: AppConstants.surface,
              labelStyle: TextStyle(color: _environment == scene.$1 ? Colors.white : _ink, fontSize: 10, fontWeight: FontWeight.w800),
              side: BorderSide(color: _environment == scene.$1 ? _plum : const Color(0xFF403249)),
            )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        _controlPanel(
          title: '02 / POSE & MOVEMENT',
          subtitle: 'See how your twin presents the outfit.',
          child: Wrap(
            spacing: 8, runSpacing: 8,
            children: _poses.map((pose) => ChoiceChip(
              label: Text(pose.$2),
              selected: _pose == pose.$1,
              onSelected: (_) => setState(() => _pose = pose.$1),
              selectedColor: _plum,
              backgroundColor: AppConstants.surface,
              labelStyle: TextStyle(color: _pose == pose.$1 ? Colors.white : _ink, fontSize: 10, fontWeight: FontWeight.w800),
              side: BorderSide(color: _pose == pose.$1 ? _plum : const Color(0xFF403249)),
            )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        _controlPanel(
          title: '03 / GARMENT APPEARANCE',
          subtitle: 'Preview the selected style in another colour.',
          child: Wrap(
            spacing: 12, runSpacing: 12,
            children: _colors.map((hex) => InkWell(
              onTap: () => setState(() => _garmentColor = hex),
              borderRadius: BorderRadius.circular(30),
              child: Container(
                width: 34, height: 34,
                decoration: BoxDecoration(
                  color: Color(int.parse(hex.substring(1), radix: 16) + 0xFF000000),
                  shape: BoxShape.circle,
                  border: Border.all(color: _garmentColor == hex ? _plum : Colors.white, width: _garmentColor == hex ? 3 : 1),
                ),
                child: _garmentColor == hex ? const Icon(Icons.check_rounded, color: Colors.white, size: 16) : null,
              ),
            )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        _controlPanel(
          title: '04 / MODEL QUALITY',
          subtitle: 'Fast mode is the default for mobile data. Increase detail when needed.',
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'low', label: Text('Fast')),
              ButtonSegment(value: 'medium', label: Text('Balanced')),
              ButtonSegment(value: 'high', label: Text('Detail')),
            ],
            selected: {_quality},
            onSelectionChanged: (value) => setState(() => _quality = value.first),
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF33253D), borderRadius: BorderRadius.circular(16)),
          child: const Text(
            'FitCheck reuses the character settings saved in your My Twin / Avatar Atelier on this device. The selected garment is represented by the closest available 3D outfit preset. Exact tailor garment geometry, fabric texture and physical cloth drape still require a dedicated garment asset and fitting engine.',
            style: TextStyle(color: _ink, fontSize: 10, height: 1.5),
          ),
        ),
      ]);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 7, child: stage),
              const SizedBox(width: 18),
              SizedBox(width: 330, child: controls),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              stage,
              const SizedBox(height: 18),
              controls,
            ]),
      );
    }),
  );

  Widget _personalisedViewer(bool wide) {
    final fallback = Avatar3DViewer(
      outfit: widget.outfit,
      height: wide ? 690 : 570,
      environment: _environment,
      animation: _pose,
      detail: _quality,
      outfitColor: _garmentColor,
    );
    if (Firebase.apps.isEmpty) return fallback;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return fallback;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').doc(user.uid)
          .collection('measurements').doc('profile').snapshots(),
      builder: (context, snapshot) {
        final raw = snapshot.data?.data()?['values'];
        final values = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
        const modelKeys = {'height':'height','bust':'bust','waist':'waist','hips':'hips','shoulder':'shoulders','armLength':'armLength','inseam':'inseam'};
        final measurements = <String, double>{};
        for (final entry in modelKeys.entries) {
          final value = values[entry.key];
          if (value is num && value > 0) measurements[entry.value] = value.toDouble();
        }
        return Avatar3DViewer(
          outfit: widget.outfit,
          height: wide ? 690 : 570,
          environment: _environment,
          animation: _pose,
          detail: _quality,
          outfitColor: _garmentColor,
          modelMeasurements: measurements.isEmpty ? null : measurements,
        );
      },
    );
  }

  Widget _selectedLookCard() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFF7F0E6), borderRadius: BorderRadius.circular(18)),
    child: Row(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: SizedBox(
          width: 58, height: 72,
          child: widget.style.imageUrl.isEmpty
            ? const ColoredBox(color: Color(0xFF33253D), child: Icon(Icons.checkroom_rounded, color: _plum))
            : CachedNetworkImage(imageUrl: widget.style.imageUrl, fit: BoxFit.cover),
        ),
      ),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('SELECTED GARMENT', style: TextStyle(color: Color(0xFF4A3A2B), fontSize: 8, letterSpacing: 1.2, fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        Text(widget.style.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(widget.style.category, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ])),
      const Icon(Icons.checkroom_rounded, color: Color(0xFF4A3A2B), size: 22),
    ]),
  );

  Widget _controlPanel({required String title, required String subtitle, required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFF403249))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: _ink, fontSize: 9, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: _muted, fontSize: 10)),
      const SizedBox(height: 11),
      child,
    ]),
  );
}
