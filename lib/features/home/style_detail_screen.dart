import 'package:cached_network_image/cached_network_image.dart';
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
    backgroundColor: const Color(0xFFFAF9F6),
    appBar: AppBar(
      backgroundColor: const Color(0xFFFAF9F6),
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
                ? const ColoredBox(color: Color(0xFFECE3EA), child: Icon(Icons.checkroom_rounded, size: 70, color: _plum))
                : CachedNetworkImage(
                    imageUrl: style.imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFFECE3EA), child: Icon(Icons.checkroom_rounded, size: 70, color: _plum)),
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
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFEAE3DC))),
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

class StyleTryOnScreen extends StatelessWidget {
  const StyleTryOnScreen({super.key, required this.style, required this.outfit});
  final StyleModel style;
  final String outfit;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF9F6),
    appBar: AppBar(
      backgroundColor: const Color(0xFFFAF9F6),
      foregroundColor: _ink,
      elevation: 0,
      title: const Text('Your style preview', style: TextStyle(fontWeight: FontWeight.w900)),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF21152A), borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 76,
                height: 94,
                child: style.imageUrl.isEmpty
                    ? const ColoredBox(color: Color(0xFFECE3EA), child: Icon(Icons.checkroom_rounded))
                    : CachedNetworkImage(imageUrl: style.imageUrl, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('SELECTED SAMPLE', style: TextStyle(color: Color(0xFFE6D5B7), fontSize: 8, letterSpacing: 1.3, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(style.name, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(style.category, style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ])),
          ]),
        ),
        const SizedBox(height: 15),
        const Text('YOUR DIGITAL TWIN', style: TextStyle(color: _plum, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
        const SizedBox(height: 9),
        Avatar3DViewer(outfit: outfit, height: 720),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: const Color(0xFFECE3EA), borderRadius: BorderRadius.circular(15)),
          child: const Text(
            'Your selected tailor sample is loaded into the 3D fitting studio. Adjust your body dimensions in centimetres or inches, then refine your appearance and garment settings. The current engine uses the closest supported outfit preset; exact garment geometry, fabric texture, measurement-to-pattern transfer and physical drape are not connected yet.',
            style: TextStyle(color: _ink, fontSize: 11, height: 1.5),
          ),
        ),
      ],
    ),
  );
}
