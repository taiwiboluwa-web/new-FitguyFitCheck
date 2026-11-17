import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_constants.dart';

const _ink = Color(0xFFF7F0E6);
const _plum = Color(0xFF754A91);
const _gold = Color(0xFFD9B86C);

class BodyScanScreen extends StatefulWidget {
  const BodyScanScreen({super.key});

  @override
  State<BodyScanScreen> createState() => _BodyScanScreenState();
}

class _BodyScanScreenState extends State<BodyScanScreen> {
  static const _views = <String, String>{
    'front': 'Front view',
    'left': 'Side view',
    'back': 'Back view',
  };
  final _picker = ImagePicker();
  final _height = TextEditingController();
  final Map<String, Uint8List> _photos = {};
  String _heightUnit = 'cm';
  bool _consented = false;
  bool _saveReference = true;
  bool _busy = false;
  String? _error;
  int get _completed => _photos.length;

  @override
  void dispose() {
    _height.dispose();
    super.dispose();
  }

  Future<void> _capture(String view) async {
    if (_busy) return;
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 2000,
        imageQuality: 88,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.length > 15 * 1024 * 1024) {
        setState(() => _error = 'That photo is larger than 15 MB. Please retake it.');
        return;
      }
      setState(() {
        _photos[view] = bytes;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Camera could not open. Check camera permission and try again.');
    }
  }

  Future<void> _submitScan() async {
    if (Firebase.apps.isEmpty) {
      setState(() => _error = 'Camera capture is available in this preview, but secure saving needs the live Firebase sign-in and Storage connection.');
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    final enteredHeight = double.tryParse(_height.text.trim());
    final height = enteredHeight == null ? null : enteredHeight * (_heightUnit == 'in' ? 2.54 : 1);
    if (user == null) {
      setState(() => _error = 'Please sign in before saving a private body scan.');
      return;
    }
    if (!_consented) {
      setState(() => _error = 'Please confirm that you understand how these photos will be used.');
      return;
    }
    if (_photos.length != _views.length) {
      setState(() => _error = 'Capture all three views before continuing.');
      return;
    }
    if (height == null || height < 100 || height > 230) {
      setState(() => _error = 'Enter a valid height (100–230 cm) to help calibrate the scan.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final db = FirebaseFirestore.instance;
      final storage = FirebaseStorage.instance;
      final scan = db.collection('users').doc(user.uid).collection('body_scans').doc();
      final photoPaths = <String, String>{};

      for (final entry in _photos.entries) {
        final path = 'users/${user.uid}/body_scans/${scan.id}/${entry.key}.jpg';
        final ref = storage.ref(path);
        await ref.putData(
          entry.value,
          SettableMetadata(contentType: 'image/jpeg', customMetadata: {
            'ownerUid': user.uid,
            'scanId': scan.id,
            'view': entry.key,
          }),
        );
        photoPaths[entry.key] = path;
      }

      await scan.set({
        'scanId': scan.id,
        'ownerUid': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'heightCm': height,
        'photoPaths': photoPaths,
        'analysisStatus': 'awaiting_ai_service',
        'analysisProvider': null,
        'measurements': <String, dynamic>{},
        'measurementUnits': 'cm',
        'isSavedBodyReference': _saveReference,
        'consent': {
          'photoCapture': true,
          'privateBodyAnalysis': true,
          'tailorSharing': false,
          'consentedAt': FieldValue.serverTimestamp(),
        },
        'modelStatus': 'not_generated',
      });

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Your scan is safely submitted'),
          content: const Text(
            'Your three private photos and height reference are saved. The AI measurement service is not connected yet, so no measurements or 3D body model have been invented. Your scan is marked as awaiting analysis.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Continue')),
          ],
        ),
      );
      if (mounted) Navigator.pop(context, scan.id);
    } catch (e) {
      setState(() => _error = 'We could not save your scan. Your photos remain on this screen; please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF100B18),
        foregroundColor: _ink,
        elevation: 0,
        title: const Text('Body Studio', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppConstants.surface,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('YOUR PRIVATE FITTING TWIN', style: TextStyle(color: _gold, fontSize: 9, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  const Text('Three views.\nA more personal fit.', style: TextStyle(color: Colors.white, fontSize: 27, height: 1.08, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Text('Take clear, full-body photos in fitted clothing. Keep your camera level and your whole body inside the frame.', style: TextStyle(color: Colors.white.withValues(alpha: .76), height: 1.5, fontSize: 12)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _ProgressPill(label: 'PHOTOS', value: '$_completed / 3')),
                      const SizedBox(width: 8),
                      const Expanded(child: _ProgressPill(label: 'PRIVACY', value: 'PRIVATE')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('Before you begin', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _ink)),
            const SizedBox(height: 8),
            const _Tip('Wear close-fitting clothes, without a jacket or bulky layers.'),
            const _Tip('Stand naturally, arms slightly away from your sides, feet visible.'),
            const _Tip('Use even lighting and a plain background; ask someone to take the photos.'),
            const _Tip('Do not use mirrors, filters, wide-angle effects or cropped images.'),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _height,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Your height',
                      hintText: _heightUnit == 'cm' ? 'e.g. 172' : 'e.g. 67.7',
                      suffixText: _heightUnit,
                      filled: true,
                      fillColor: AppConstants.elevatedSurface,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'cm', label: Text('CM')),
                    ButtonSegment(value: 'in', label: Text('IN')),
                  ],
                  selected: {_heightUnit},
                  onSelectionChanged: (value) {
                    final next = value.first;
                    if (next == _heightUnit) return;
                    final current = double.tryParse(_height.text.trim());
                    if (current != null) {
                      final converted = current * (next == 'in' ? 1 / 2.54 : 2.54);
                      _height.text = converted.toStringAsFixed(1);
                    }
                    setState(() => _heightUnit = next);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Capture your full-body views', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _ink)),
            const SizedBox(height: 10),
            ..._views.entries.map((entry) => _PhotoStep(
              title: entry.value,
              subtitle: entry.key == 'front'
                  ? 'Face the camera, stand straight and keep your arms slightly apart.'
                  : entry.key == 'left'
                      ? 'Turn 90° sideways, keeping your posture relaxed.'
                      : 'Turn away from the camera; keep shoulders, waist and feet visible.',
              bytes: _photos[entry.key],
              onTap: () => _capture(entry.key),
            )),
            const SizedBox(height: 14),
            CheckboxListTile(
              value: _saveReference,
              onChanged: (value) => setState(() => _saveReference = value ?? false),
              contentPadding: EdgeInsets.zero,
              activeColor: _plum,
              title: const Text('Save as my reusable private body reference', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              subtitle: const Text('You can reuse it for future fitting sessions. It is not shared with tailors automatically.', style: TextStyle(fontSize: 10, height: 1.4)),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            CheckboxListTile(
              value: _consented,
              onChanged: (value) => setState(() => _consented = value ?? false),
              contentPadding: EdgeInsets.zero,
              activeColor: _plum,
              title: const Text('I consent to private body-scan processing', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              subtitle: const Text('Photos and body measurements are sensitive personal data. FitCheck will keep tailor sharing off until I approve it.', style: TextStyle(fontSize: 10, height: 1.4)),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            if (_error != null) Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
            ),
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _busy ? null : _submitScan,
                style: FilledButton.styleFrom(backgroundColor: _ink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: _busy
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Save my body scan', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Accuracy note: a photo scan is an estimate, not a certified tape measurement. FitCheck must connect and validate its measurement model before showing AI-generated centimetre values or recommending them to a tailor.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10, height: 1.5, color: Color(0xFFB8AABD)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressPill extends StatelessWidget {
  const _ProgressPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white60, fontSize: 8, letterSpacing: 1.2)),
      const SizedBox(height: 4),
      Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
    ]),
  );
}

class _Tip extends StatelessWidget {
  const _Tip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.check_circle_outline_rounded, color: _plum, size: 17),
      const SizedBox(width: 9),
      Expanded(child: Text(text, style: const TextStyle(fontSize: 11, height: 1.45, color: Color(0xFFB8AABD)))),
    ]),
  );
}

class _PhotoStep extends StatelessWidget {
  const _PhotoStep({required this.title, required this.subtitle, required this.bytes, required this.onTap});
  final String title;
  final String subtitle;
  final Uint8List? bytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFF403249))),
    child: Row(children: [
      Container(
        width: 72,
        height: 92,
        decoration: BoxDecoration(color: const Color(0xFF33253D), borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        child: bytes == null
            ? const Icon(Icons.person_outline_rounded, size: 42, color: _plum)
            : Image.memory(bytes!, fit: BoxFit.cover),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _ink)),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(fontSize: 10, height: 1.4, color: Color(0xFFB8AABD))),
        const SizedBox(height: 8),
        Text(bytes == null ? 'NOT CAPTURED' : 'PHOTO READY', style: TextStyle(fontSize: 8, letterSpacing: 1, fontWeight: FontWeight.w900, color: bytes == null ? _plum : Colors.green.shade700)),
      ])),
      const SizedBox(width: 8),
      IconButton(
        tooltip: bytes == null ? 'Open camera' : 'Retake photo',
        onPressed: onTap,
        icon: Icon(bytes == null ? Icons.camera_alt_outlined : Icons.refresh_rounded, color: _plum),
      ),
    ]),
  );
}
