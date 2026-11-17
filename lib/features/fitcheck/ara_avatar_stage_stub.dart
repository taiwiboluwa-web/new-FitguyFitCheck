import 'package:flutter/material.dart';

void updateAraAvatarStage({String? outfit, String environment = 'studio', String animation = 'idle', String detail = 'low', String outfitColor = '#60466b', Map<String, double>? modelMeasurements, String? modelPresentation}) {}

Widget buildAraAvatarStage(double height, {String? outfit, Map<String, double>? modelMeasurements, String? modelPresentation, String environment = 'studio', String animation = 'idle', String detail = 'low', String outfitColor = '#60466b'}) => Container(
  height: height,
  width: double.infinity,
  decoration: BoxDecoration(
    color: const Color(0xFF21152A),
    borderRadius: BorderRadius.circular(23),
    border: Border.all(color: const Color(0xFFD8B98A).withValues(alpha: .3)),
  ),
  child: const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.view_in_ar_rounded, color: Color(0xFFE6D5B7), size: 38),
          SizedBox(height: 14),
          Text('Ara 3D character studio', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          SizedBox(height: 7),
          Text(
            'The live character generator is currently available in the FitCheck web experience. A native GLB export will be added for this device.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFD1C4D2), fontSize: 11, height: 1.5),
          ),
        ],
      ),
    ),
  ),
);
