import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MeasurementProfileScreen extends StatefulWidget {
  const MeasurementProfileScreen({super.key});

  @override
  State<MeasurementProfileScreen> createState() => _MeasurementProfileScreenState();
}

class _MeasurementProfileScreenState extends State<MeasurementProfileScreen> {
  static const fields = <String, String>{
    'height': 'Height',
    'chest': 'Chest',
    'bust': 'Bust',
    'waist': 'Waist',
    'hips': 'Hips',
    'shoulderWidth': 'Shoulder width',
    'armLength': 'Arm length',
    'sleeveLength': 'Sleeve length',
    'neck': 'Neck',
    'upperArm': 'Upper arm',
    'wrist': 'Wrist',
    'thigh': 'Thigh',
    'inseam': 'Inseam',
    'outseam': 'Outseam',
    'garmentLength': 'Preferred garment length',
  };

  final Map<String, TextEditingController> _controllers = {
    for (final key in fields.keys) key: TextEditingController(),
  };
  bool _loading = true;
  bool _saving = false;

  DocumentReference<Map<String, dynamic>>? get _profileRef {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance.collection('users').doc(uid)
        .collection('measurements').doc('profile');
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ref = _profileRef;
      if (ref == null) return;
      final snapshot = await ref.get();
      final values = Map<String, dynamic>.from(snapshot.data()?['values'] as Map? ?? {});
      for (final entry in values.entries) {
        _controllers[entry.key]?.text = entry.value.toString();
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved measurements could not be loaded. You can still enter new values.')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final ref = _profileRef;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (ref == null || uid == null) return;
    final values = <String, double>{};
    for (final entry in _controllers.entries) {
      final raw = entry.value.text.trim();
      if (raw.isEmpty) continue;
      final value = double.tryParse(raw);
      if (value == null || value <= 0 || value > 300) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Check the ${fields[entry.key]} value. Enter a positive measurement in centimetres.')),
        );
        return;
      }
      values[entry.key] = value;
    }
    if (values.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter at least one measurement before saving.')));
      return;
    }

    setState(() => _saving = true);
    try {
      final existing = await ref.get();
      await ref.set({
        'userId': uid,
        'values': values,
        'unit': 'cm',
        'source': 'customer_manual',
        'customerConfirmed': true,
        'updatedAt': FieldValue.serverTimestamp(),
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your measurement profile has been saved.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Measurements could not be saved. Please check your connection.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My measurements')),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF33253D),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Enter your measurements in centimetres. These are customer-entered values, not AI estimates. You can review and correct them at any time. AI body inference and confidence scoring will only appear after a real scanning service is connected.',
                style: TextStyle(fontSize: 11, height: 1.55, color: Color(0xFFF7F0E6)),
              ),
            ),
            const SizedBox(height: 18),
            const Text('BODY MEASUREMENTS · CM', style: TextStyle(fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            ...fields.entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: TextField(
                controller: _controllers[entry.key],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: entry.value,
                  suffixText: 'cm',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
                ),
              ),
            )),
            const SizedBox(height: 12),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save measurement profile'),
              ),
            ),
          ],
        ),
  );
}
