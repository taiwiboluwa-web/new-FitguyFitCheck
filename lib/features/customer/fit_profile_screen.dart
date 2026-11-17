import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../models/measurements_model.dart';
import '../../providers/app_providers.dart';

class FitProfileScreen extends ConsumerStatefulWidget {
  const FitProfileScreen({super.key});

  @override
  ConsumerState<FitProfileScreen> createState() => _FitProfileScreenState();
}

class _FitProfileScreenState extends ConsumerState<FitProfileScreen> {
  static const _fields = <String>[
    'Bust', 'Waist', 'Hips', 'Shoulder', 'Arm length',
    'Sleeve', 'Neck', 'Thigh', 'Inseam', 'Dress length',
  ];
  static const _tones = <Color>[
    Color(0xFFF3D0B5), Color(0xFFDCA783), Color(0xFFB97850),
    Color(0xFF8C5138), Color(0xFF573323),
  ];

  final _formKey = GlobalKey<FormState>();
  final _height = TextEditingController();
  final Map<String, TextEditingController> _controllers = {
    for (final field in _fields) field: TextEditingController(),
  };
  bool _inches = false;
  bool _loading = true;
  bool _saving = false;
  int _tone = 3;
  String _shape = 'balanced';
  String? _error;
  String? _success;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _height.dispose();
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final uid = ref.read(firebaseAuthProvider).currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() { _loading = false; _error = 'Sign in to manage your fit profile.'; });
      return;
    }
    try {
      final profile = await ref.read(userRepositoryProvider).getLatestMeasurements(uid);
      if (profile != null && mounted) {
        setState(() {
          _inches = profile.unit == 'in';
          _tone = profile.skinTone.clamp(1, 5).toInt();
          _shape = profile.bodyShape;
          final height = profile.heightCm;
          if (height != null) _height.text = _inches ? (height / 2.54).toStringAsFixed(1) : height.toStringAsFixed(1);
          for (final entry in profile.values.entries) {
            final controller = _controllers[entry.key];
            if (controller != null) controller.text = entry.value.toStringAsFixed(1);
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Your saved fit profile could not be loaded.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _changeUnit(bool inches) {
    if (_inches == inches) return;
    final factor = inches ? 1 / 2.54 : 2.54;
    for (final controller in _controllers.values) {
      final value = double.tryParse(controller.text);
      if (value != null) controller.text = (value * factor).toStringAsFixed(1);
    }
    final height = double.tryParse(_height.text);
    if (height != null) _height.text = (height * factor).toStringAsFixed(1);
    setState(() { _inches = inches; _success = null; });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = ref.read(firebaseAuthProvider).currentUser?.uid;
    if (uid == null) {
      setState(() => _error = 'Your session has expired. Sign in again.');
      return;
    }
    setState(() { _saving = true; _error = null; _success = null; });
    try {
      final values = <String, double>{};
      for (final entry in _controllers.entries) {
        final value = double.tryParse(entry.value.text.trim());
        if (value != null) values[entry.key] = value;
      }
      final enteredHeight = double.tryParse(_height.text.trim());
      final heightCm = enteredHeight == null ? null : (_inches ? enteredHeight * 2.54 : enteredHeight);
      final now = DateTime.now();
      await ref.read(userRepositoryProvider).saveMeasurements(MeasurementsModel(
        id: now.microsecondsSinceEpoch.toString(),
        userId: uid,
        values: values,
        unit: _inches ? 'in' : 'cm',
        bodyShape: _shape,
        skinTone: _tone,
        heightCm: heightCm,
        createdAt: now,
      ));
      if (mounted) setState(() => _success = 'Your private fit profile has been saved.');
    } catch (_) {
      if (mounted) setState(() => _error = 'We could not save your measurements. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.background,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        const Text('YOUR PRIVATE FIT IDENTITY',
                            style: TextStyle(color: AppConstants.gold, fontSize: 9, letterSpacing: 1.7, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 10),
                        const Text('Made to fit you.',
                            style: TextStyle(color: AppConstants.primaryText, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1)),
                        const SizedBox(height: 8),
                        const Text('Save your fit details once. You stay in control of when a maker receives them.',
                            style: TextStyle(color: AppConstants.muted, fontSize: 13, height: 1.5)),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(color: AppConstants.primaryText, borderRadius: BorderRadius.circular(20)),
                          child: const Row(children: [
                            Icon(Icons.lock_outline_rounded, color: AppConstants.gold, size: 22),
                            SizedBox(width: 12),
                            Expanded(child: Text('Your measurements are private. They are not sent with a booking enquiry.',
                                style: TextStyle(color: Colors.white, fontSize: 11, height: 1.5))),
                          ]),
                        ),
                        const SizedBox(height: 24),
                        Form(
                          key: _formKey,
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              const Expanded(child: Text('Measurement details', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppConstants.primaryText))),
                              SegmentedButton<bool>(
                                segments: const [ButtonSegment(value: false, label: Text('CM')), ButtonSegment(value: true, label: Text('IN'))],
                                selected: {_inches},
                                onSelectionChanged: (selection) => _changeUnit(selection.first),
                              ),
                            ]),
                            const SizedBox(height: 15),
                            _MeasurementField(
                              label: 'Height',
                              controller: _height,
                              unit: _inches ? 'in' : 'cm',
                              min: _inches ? 35 : 90,
                              max: _inches ? 98 : 250,
                              requiredField: false,
                            ),
                            const SizedBox(height: 10),
                            ..._fields.map((field) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _MeasurementField(
                                label: field,
                                controller: _controllers[field]!,
                                unit: _inches ? 'in' : 'cm',
                                min: _inches ? 1 : 2,
                                max: _inches ? 100 : 250,
                                requiredField: ['Bust', 'Waist', 'Hips'].contains(field),
                              ),
                            )),
                            const SizedBox(height: 14),
                            const Text('Body silhouette', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
                            const SizedBox(height: 10),
                            Wrap(spacing: 8, runSpacing: 8, children: ['slim', 'balanced', 'curvy', 'athletic', 'plus'].map((shape) => ChoiceChip(
                              label: Text(shape[0].toUpperCase() + shape.substring(1)),
                              selected: _shape == shape,
                              onSelected: (_) => setState(() => _shape = shape),
                              selectedColor: const Color(0xFFECE3EA),
                            )).toList()),
                            const SizedBox(height: 20),
                            const Text('Avatar skin tone', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
                            const SizedBox(height: 12),
                            Row(children: List.generate(_tones.length, (i) => GestureDetector(
                              onTap: () => setState(() => _tone = i + 1),
                              child: Container(
                                width: 42, height: 42,
                                margin: const EdgeInsets.only(right: 12),
                                decoration: BoxDecoration(
                                  color: _tones[i], shape: BoxShape.circle,
                                  border: Border.all(color: _tone == i + 1 ? AppConstants.primaryText : Colors.white, width: _tone == i + 1 ? 3 : 1),
                                ),
                                child: _tone == i + 1 ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                              ),
                            ))),
                          ]),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                        ],
                        if (_success != null) ...[
                          const SizedBox(height: 14),
                          Text(_success!, style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.w700)),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(backgroundColor: AppConstants.primaryText, foregroundColor: Colors.white),
                            child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Text('Save my fit profile', style: TextStyle(fontWeight: FontWeight.w800)),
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
}

class _MeasurementField extends StatelessWidget {
  const _MeasurementField({
    required this.label,
    required this.controller,
    required this.unit,
    required this.min,
    required this.max,
    required this.requiredField,
  });

  final String label, unit;
  final TextEditingController controller;
  final double min, max;
  final bool requiredField;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, suffixText: unit),
    validator: (value) {
      final raw = value?.trim() ?? '';
      if (raw.isEmpty) return requiredField ? 'Enter your $label measurement.' : null;
      final number = double.tryParse(raw);
      if (number == null || number < min || number > max) {
        return 'Enter a valid value between ${min.toStringAsFixed(0)} and ${max.toStringAsFixed(0)} $unit.';
      }
      return null;
    },
  );
}
