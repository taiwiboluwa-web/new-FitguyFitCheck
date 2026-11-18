import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_constants.dart';

class OutfitListingEditorScreen extends StatefulWidget {
  const OutfitListingEditorScreen({super.key});
  @override State<OutfitListingEditorScreen> createState() => _OutfitListingEditorScreenState();
}

class _OutfitListingEditorScreenState extends State<OutfitListingEditorScreen> {
  static const _categories = ['Ankara', 'Lace', 'Asoebi', 'Agbada', 'Corporate'];
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _days = TextEditingController(text: '7');
  final _picker = ImagePicker();
  String _category = _categories.first;
  Uint8List? _image;
  bool _saving = false;
  String? _error;

  @override void dispose() { _title.dispose(); _description.dispose(); _price.dispose(); _days.dispose(); super.dispose(); }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 86);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) { setState(() => _error = 'Choose an image smaller than 10 MB.'); return; }
    setState(() { _image = bytes; _error = null; });
  }

  Future<void> _publish() async {
    final user = FirebaseAuth.instance.currentUser;
    final price = int.tryParse(_price.text.trim());
    final days = int.tryParse(_days.text.trim());
    if (user == null) { setState(() => _error = 'Sign in to publish an outfit.'); return; }
    if (_title.text.trim().isEmpty || price == null || price < 1000 || days == null || days < 1 || days > 180 || _image == null) {
      setState(() => _error = 'Add a title, image, valid price and production time (1–180 days).');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      final db = FirebaseFirestore.instance;
      final doc = db.collection('outfits').doc();
      final path = 'users/' + user.uid + '/marketplace_outfits/' + doc.id + '.jpg';
      final imageRef = FirebaseStorage.instance.ref(path);
      await imageRef.putData(_image!, SettableMetadata(contentType: 'image/jpeg', customMetadata: {'ownerUid': user.uid, 'outfitId': doc.id}));
      final imageUrl = await imageRef.getDownloadURL();
      final profile = await db.collection('users').doc(user.uid).get();
      await doc.set({
        'tailorId': user.uid,
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'category': _category,
        'priceNGN': price,
        'productionDays': days,
        'garmentImageUrl': imageUrl,
        'vendorName': profile.data()?['fullName'] ?? user.displayName ?? 'FitCheck designer',
        'vendorRating': 0,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _title.clear(); _description.clear(); _price.clear(); _days.text = '7';
      setState(() { _image = null; _category = _categories.first; });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your outfit is now published on FitCheck Marketplace.')));
    } on FirebaseException catch (error) {
      setState(() => _error = error.message ?? 'Could not publish. Confirm that your designer account is verified.');
    } catch (_) {
      setState(() => _error = 'We could not publish this outfit. Please retry.');
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppConstants.background,
    appBar: AppBar(title: const Text('Publish an outfit')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
      const Text('BRING YOUR WORK TO THE MARKET', style: TextStyle(fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900, color: AppConstants.gold)),
      const SizedBox(height: 8),
      const Text('List a finished design.', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
      const SizedBox(height: 7),
      const Text('Customers can preview the garment, try it on their saved avatar and book an order.', style: TextStyle(fontSize: 11, height: 1.5, color: AppConstants.muted)),
      const SizedBox(height: 18),
      Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppConstants.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(onTap: _saving ? null : _pickImage, borderRadius: BorderRadius.circular(15), child: Container(
          height: 180, width: double.infinity, clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppConstants.border)),
          child: _image == null ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_a_photo_outlined, size: 31, color: AppConstants.primary), SizedBox(height: 8), Text('Upload garment photo', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)), Text('Use a clear front view · JPG · up to 10 MB', style: TextStyle(fontSize: 9, color: AppConstants.muted))]) : Image.memory(_image!, fit: BoxFit.cover),
        )),
        const SizedBox(height: 13),
        TextField(controller: _title, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Outfit name')),
        const SizedBox(height: 10),
        TextField(controller: _description, maxLines: 2, decoration: const InputDecoration(labelText: 'Description (optional)')),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(value: _category, decoration: const InputDecoration(labelText: 'Category'), items: _categories.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: _saving ? null : (v) { if (v != null) setState(() => _category = v); }),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: _price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price (₦)', hintText: 'e.g. 85000'))),
          const SizedBox(width: 10),
          Expanded(child: TextField(controller: _days, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Production days'))),
        ]),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(fontSize: 11, color: Colors.red))),
        const SizedBox(height: 15),
        SizedBox(height: 52, width: double.infinity, child: FilledButton(onPressed: _saving ? null : _publish, child: _saving ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Publish outfit to Marketplace'))),
      ])),
    ])),
  );
}
