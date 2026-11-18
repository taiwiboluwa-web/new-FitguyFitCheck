import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_constants.dart';
import 'marketplace_seller_orders.dart';

class SupplierStudioScreen extends StatefulWidget {
  const SupplierStudioScreen({super.key});
  @override State<SupplierStudioScreen> createState() => _SupplierStudioScreenState();
}

class _SupplierStudioScreenState extends State<SupplierStudioScreen> {
  static const _categories = ['Fabrics', 'Sewing Machines', 'Threads & Needles', 'Mannequins', 'Accessories'];
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController(text: '1');
  final _picker = ImagePicker();
  String _category = _categories.first;
  Uint8List? _image;
  bool _saving = false;
  String? _error;

  @override void dispose() { _title.dispose(); _description.dispose(); _price.dispose(); _stock.dispose(); super.dispose(); }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1800, imageQuality: 86);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      setState(() => _error = 'Choose an image smaller than 10 MB.');
      return;
    }
    setState(() { _image = bytes; _error = null; });
  }

  Future<void> _publish() async {
    final user = FirebaseAuth.instance.currentUser;
    final price = int.tryParse(_price.text.trim());
    final stock = int.tryParse(_stock.text.trim());
    if (user == null) { setState(() => _error = 'Sign in to publish a supplier listing.'); return; }
    if (_title.text.trim().isEmpty || price == null || price < 1000 || stock == null || stock < 0 || _image == null) {
      setState(() => _error = 'Add a title, image, valid price (minimum ₦1,000) and stock quantity.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      final db = FirebaseFirestore.instance;
      final doc = db.collection('tailoring_assets').doc();
      final path = 'users/' + user.uid + '/marketplace_assets/' + doc.id + '.jpg';
      final storageRef = FirebaseStorage.instance.ref(path);
      await storageRef.putData(_image!, SettableMetadata(contentType: 'image/jpeg', customMetadata: {'ownerUid': user.uid, 'assetId': doc.id}));
      final imageUrl = await storageRef.getDownloadURL();
      final profile = await db.collection('users').doc(user.uid).get();
      await doc.set({
        'supplierId': user.uid,
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'category': _category,
        'priceNGN': price,
        'stockCount': stock,
        'imageUrl': imageUrl,
        'vendorName': profile.data()?['fullName'] ?? user.displayName ?? 'FitCheck supplier',
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _title.clear(); _description.clear(); _price.clear(); _stock.text = '1';
      setState(() { _image = null; _category = _categories.first; });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your supply is now listed on FitCheck Marketplace.')));
    } on FirebaseException catch (error) {
      setState(() => _error = error.message ?? 'The listing could not be published. Check your supplier verification.');
    } catch (_) {
      setState(() => _error = 'We could not publish this listing. Please retry.');
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Sign in to open Supplier Studio.')));
    return Scaffold(
      backgroundColor: AppConstants.background,
      body: SafeArea(child: CustomScrollView(slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 30), sliver: SliverList.list(children: [
          const Text('FITCHECK / SUPPLIER STUDIO', style: TextStyle(fontSize: 9, letterSpacing: 1.6, fontWeight: FontWeight.w900, color: AppConstants.gold)),
          const SizedBox(height: 8),
          const Text('Your materials.\nA wider market.', style: TextStyle(fontSize: 28, height: 1.08, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
          const SizedBox(height: 8),
          const Text('Publish verified tailoring supplies and manage your available stock.', style: TextStyle(fontSize: 12, height: 1.5, color: AppConstants.muted)),
          const SizedBox(height: 20),
          Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppConstants.border)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('PUBLISH A SUPPLY', style: TextStyle(fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900, color: AppConstants.gold)),
            const SizedBox(height: 14),
            InkWell(onTap: _saving ? null : _pickImage, borderRadius: BorderRadius.circular(15), child: Container(
              height: 150, width: double.infinity, decoration: BoxDecoration(color: AppConstants.background, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppConstants.border)),
              clipBehavior: Clip.antiAlias,
              child: _image == null ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_photo_alternate_outlined, size: 30, color: AppConstants.primary), SizedBox(height: 7), Text('Add product photo', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)), Text('JPG · up to 10 MB', style: TextStyle(fontSize: 9, color: AppConstants.muted))]) : Image.memory(_image!, fit: BoxFit.cover, width: double.infinity),
            )),
            const SizedBox(height: 13),
            TextField(controller: _title, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Product title')),
            const SizedBox(height: 10),
            TextField(controller: _description, maxLines: 2, decoration: const InputDecoration(labelText: 'Description (optional)')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(value: _category, decoration: const InputDecoration(labelText: 'Category'), items: _categories.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(), onChanged: _saving ? null : (v) { if (v != null) setState(() => _category = v); }),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(controller: _price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price (₦)', hintText: 'e.g. 25000'))),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: _stock, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock quantity'))),
            ]),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(fontSize: 11, color: Colors.red))),
            const SizedBox(height: 15),
            SizedBox(height: 50, width: double.infinity, child: FilledButton(onPressed: _saving ? null : _publish, child: _saving ? const SizedBox(width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Publish to Marketplace'))),
          ])),
          const SizedBox(height: 23),
          const Text('YOUR ACTIVE LISTINGS', style: TextStyle(fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('tailoring_assets').where('supplierId', isEqualTo: user.uid).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Text('Could not load your listings.', style: TextStyle(color: AppConstants.muted));
              if (!snapshot.hasData) return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
              if (snapshot.data!.docs.isEmpty) return const Text('Your published supplies will appear here.', style: TextStyle(fontSize: 11, color: AppConstants.muted));
              return Column(children: snapshot.data!.docs.map((doc) {
                final data = doc.data();
                final imageUrl = data['imageUrl'] as String? ?? '';
                return Container(margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppConstants.border)), child: Row(children: [
                  ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(imageUrl, width: 58, height: 58, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 58, height: 58, color: AppConstants.blush, child: const Icon(Icons.inventory_2_outlined)))),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(data['title'] as String? ?? 'Untitled supply', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                    Text(data['category'] as String? ?? '', style: const TextStyle(fontSize: 10, color: AppConstants.muted)),
                    Text('₦' + (data['priceNGN'] ?? 0).toString() + ' · ' + (data['stockCount'] ?? 0).toString() + ' in stock', style: const TextStyle(fontSize: 10, color: AppConstants.primary)),
                  ])),
                  Icon(data['isActive'] == true ? Icons.check_circle : Icons.pause_circle, color: AppConstants.gold, size: 18),
                ]));
              }).toList());
            },
          ),
          const SizedBox(height: 22),
          MarketplaceSellerOrdersSection(sellerUid: user.uid),
        ])),
      ])),
    );
  }
}
