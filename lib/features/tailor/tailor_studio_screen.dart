import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_constants.dart';
import '../fitcheck/avatar_3d_viewer.dart';
import '../marketplace/outfit_listing_editor_screen.dart';
import '../marketplace/marketplace_seller_orders.dart';

const _studioInk = AppConstants.primaryText;
const _studioPlum = AppConstants.primary;
const _studioGold = AppConstants.gold;
const _studioMuted = AppConstants.muted;

class TailorStudioScreen extends ConsumerStatefulWidget {
  const TailorStudioScreen({super.key});

  @override
  ConsumerState<TailorStudioScreen> createState() => _TailorStudioScreenState();
}

class _TailorStudioScreenState extends ConsumerState<TailorStudioScreen> {
  int _section = 0;
  final _sections = const ['Overview', 'My pieces', 'Sketchbook', 'Client book'];

  @override
  Widget build(BuildContext context) {
    if (const bool.fromEnvironment('FITCHECK_DEMO')) return const _TailorStudioDemoScreen();
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const _StudioPage(
        title: 'Fashion Studio',
        subtitle: 'Sign in to manage your creative workspace.',
        child: Center(child: Text('Your studio is available after signing in.')),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 43, height: 43,
                        decoration: BoxDecoration(color: _studioInk, borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.design_services_rounded, color: _studioGold),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('FITCHECK / FASHION STUDIO', style: TextStyle(fontSize: 9, letterSpacing: 1.4, fontWeight: FontWeight.w900, color: _studioPlum)),
                        SizedBox(height: 4),
                        Text('Your craft. Your business.', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _studioInk)),
                      ])),
                      IconButton(onPressed: () => setState(() => _section = 0), icon: const Icon(Icons.home_outlined)),
                    ]),
                    const SizedBox(height: 19),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _studioInk,
                        borderRadius: BorderRadius.circular(24),
                        gradient: const LinearGradient(colors: [Color(0xFF211426), Color(0xFF49305D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('THE DESIGNER WORKSPACE', style: TextStyle(color: _studioGold, fontSize: 9, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 9),
                        const Text('Everything you make,\nin one beautiful place.', style: TextStyle(color: Colors.white, fontSize: 25, height: 1.1, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        Text('Manage your pieces, keep client measurements, sketch new ideas and still shop FitCheck like a customer.', style: TextStyle(color: Colors.white.withValues(alpha: .75), height: 1.5, fontSize: 12)),
                        const SizedBox(height: 16),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          _StudioAction('Upload a piece', Icons.add_a_photo_outlined, () => _open(1)),
                          _StudioAction('Publish to marketplace', Icons.storefront_outlined, () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OutfitListingEditorScreen()))),
                          _StudioAction('Start a sketch', Icons.draw_outlined, () => _open(2)),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 20),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: List.generate(_sections.length, (i) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_sections[i]),
                          selected: _section == i,
                          onSelected: (_) => setState(() => _section = i),
                          selectedColor: _studioInk,
                          backgroundColor: AppConstants.surface,
                          labelStyle: TextStyle(color: _section == i ? Colors.white : _studioInk, fontWeight: FontWeight.w700),
                          side: BorderSide(color: _section == i ? _studioInk : const Color(0xFF403249)),
                        ),
                      ))),
                    ),
                    const SizedBox(height: 20),
                    if (_section == 0) _overview(user.uid)
                    else if (_section == 1) _ProductsSection(uid: user.uid)
                    else if (_section == 2) _SketchbookSection(uid: user.uid)
                    else _ClientBookSection(uid: user.uid),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _open(int section) => setState(() => _section = section);

  Widget _overview(String uid) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Your studio at a glance', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _studioInk)),
    const SizedBox(height: 12),
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('tailor_products').where('ownerUid', isEqualTo: uid).snapshots(),
      builder: (context, snapshot) => Row(children: [
        Expanded(child: _MetricCard(label: 'Published pieces', value: '${snapshot.data?.docs.length ?? 0}', icon: Icons.checkroom_outlined)),
        const SizedBox(width: 10),
        Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('users').doc(uid).collection('client_book').snapshots(),
          builder: (context, clients) => _MetricCard(label: 'Saved clients', value: '${clients.data?.docs.length ?? 0}', icon: Icons.people_outline),
        )),
      ]),
    ),
    const SizedBox(height: 19),
    _StudioFeature(icon: Icons.storefront_outlined, title: 'Marketplace listings', detail: 'Publish finished outfits for customers to discover, try on and order.', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OutfitListingEditorScreen()))),
    _StudioFeature(icon: Icons.inventory_2_outlined, title: 'Garment catalogue', detail: 'Upload finished pieces, publish size charts and configure the display model.', onTap: () => _open(1)),
    _StudioFeature(icon: Icons.draw_outlined, title: 'Design sketchbook', detail: 'Draw freely, save concepts and return to your ideas whenever inspiration hits.', onTap: () => _open(2)),
    _StudioFeature(icon: Icons.straighten_rounded, title: 'Private client book', detail: 'Keep each client’s measurements, fitting notes and measurement unit organised.', onTap: () => _open(3)),
    _StudioFeature(icon: Icons.storefront_outlined, title: 'Customer marketplace', detail: 'Your Discover, My Twin and Try-on spaces remain available in the main navigation.', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Use Discover, My Twin and Try-on in the main navigation.')))),
    const SizedBox(height: 22),
    MarketplaceSellerOrdersSection(sellerUid: uid),
  ]);
}

class _TailorStudioDemoScreen extends StatelessWidget {
  const _TailorStudioDemoScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(22,18,22,110), children: [
      Row(children: [
        Container(width:43,height:43,decoration:BoxDecoration(color:_studioInk,borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.design_services_rounded,color:_studioGold)),
        const SizedBox(width:12),
        const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('FITCHECK / FASHION STUDIO',style:TextStyle(fontSize:9,letterSpacing:1.4,fontWeight:FontWeight.w900,color:_studioPlum)),
          SizedBox(height:4),Text('Your craft. Your business.',style:TextStyle(fontSize:22,fontWeight:FontWeight.w900,color:_studioInk)),
        ])),
      ]),
      const SizedBox(height:20),
      Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:_studioInk,borderRadius:BorderRadius.circular(24),gradient:const LinearGradient(colors:[Color(0xFF211426),Color(0xFF49305D)])),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('DESIGNER WORKSPACE PREVIEW',style:TextStyle(color:_studioGold,fontSize:9,letterSpacing:1.8,fontWeight:FontWeight.w900)),
        SizedBox(height:10),Text('Everything you make, in one beautiful place.',style:TextStyle(color:Colors.white,fontSize:25,height:1.1,fontWeight:FontWeight.w900)),
        SizedBox(height:8),Text('The live preview shows the tailor experience. Connect the production Firebase project to upload products and save private business records.',style:TextStyle(color:Colors.white70,fontSize:12,height:1.5)),
      ])),
      const SizedBox(height:18),
      const _MetricCard(label:'Published pieces',value:'03',icon:Icons.checkroom_outlined),
      const SizedBox(height:10),
      const _MetricCard(label:'Saved client profiles',value:'12',icon:Icons.people_outline),
      const SizedBox(height:20),
      _StudioFeature(icon:Icons.inventory_2_outlined,title:'Garment catalogue',detail:'Upload finished products, define size charts in cm or inches and choose the display model.',onTap:()=>_showDemoFeatureNotice(context,'Garment catalogue')),
      _StudioFeature(icon:Icons.view_in_ar_outlined,title:'Model & fit preview',detail:'Set presentation, body dimensions and preview quality. Exact garment simulation is a later engine integration.',onTap:()=>_showDemoFeatureNotice(context,'Model & fit preview')),
      _StudioFeature(icon:Icons.draw_outlined,title:'Freehand sketchbook',detail:'Sketch outfit concepts, save your drafts and build a reusable design library.',onTap:()=>_showDemoFeatureNotice(context,'Freehand sketchbook')),
      _StudioFeature(icon:Icons.straighten_rounded,title:'Private client book',detail:'Organise client measurements, fitting notes and consent to store their records.',onTap:()=>_showDemoFeatureNotice(context,'Private client book')),
      const SizedBox(height:16),
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFF33253D),borderRadius:BorderRadius.circular(16)),child:const Text('PREVIEW MODE  ·  Sample counts and content are illustrative. Saving and uploads become active when the production Firebase backend is enabled.',style:TextStyle(fontSize:10,color:_studioInk,height:1.5))),
    ])),
  );
}
void _showDemoFeatureNotice(BuildContext context, String feature) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(feature),
      content: const Text(
        'You are viewing the browser preview. This preview does not connect to a private account or save changes. Sign in to the live FitCheck app with a configured Firebase account to use this workspace.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}

class _ProductsSection extends StatefulWidget {
  const _ProductsSection({required this.uid});
  final String uid;
  @override State<_ProductsSection> createState() => _ProductsSectionState();
}

class _ProductsSectionState extends State<_ProductsSection> {
  final _picker = ImagePicker();
  final _name = TextEditingController();
  final _category = TextEditingController(text: 'Native');
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _sizeLabel = TextEditingController(text: 'Size 7 · Male');
  final _height = TextEditingController(text: '175');
  final _chest = TextEditingController(text: '96');
  final _waist = TextEditingController(text: '82');
  final _hips = TextEditingController(text: '98');
  final _shoulder = TextEditingController(text: '44');
  final _sleeve = TextEditingController(text: '62');
  final _length = TextEditingController(text: '105');
  final _garmentChest = TextEditingController(text: '102');
  final _garmentWaist = TextEditingController(text: '88');
  final _garmentHips = TextEditingController(text: '104');
  final _garmentShoulder = TextEditingController(text: '46');
  final _garmentSleeve = TextEditingController(text: '64');
  final _garmentLength = TextEditingController(text: '108');
  XFile? _image;
  String _unit = 'cm';
  String _presentation = 'Masculine';
  String _modelQuality = 'Balanced';
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name,_category,_description,_price,_sizeLabel,_height,_chest,_waist,_hips,_shoulder,_sleeve,_length,_garmentChest,_garmentWaist,_garmentHips,_garmentShoulder,_garmentSleeve,_garmentLength]) { c.dispose(); }
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (file != null && mounted) setState(() => _image = file);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open your photo library: $error')),
        );
      }
    }
  }

  double? _number(TextEditingController c) => double.tryParse(c.text.trim());

  String get _outfitPreset {
    final category = '${_name.text} ${_category.text}'.toLowerCase();
    if (category.contains('wedding') || category.contains('bridal')) return 'set_wedding_gown';
    if (category.contains('aso-ebi') || category.contains('aso ebi') || category.contains('lace')) return 'set_aso_ebi';
    if (category.contains('ankara') || category.contains('native') || category.contains('traditional')) return 'set_ankara_peplum';
    if (category.contains('gown') || category.contains('dress')) return 'set_ankara_gown';
    if (category.contains('thobe') || category.contains('kaftan')) return 'set_thobe';
    if (category.contains('suit') || category.contains('corporate')) return 'set_pantsuit';
    if (category.contains('men') || category.contains('male')) return 'set_suit_tie';
    return 'set_street_tee_jeans';
  }

  void _setUnit(String next) {
    if (next == _unit) return;
    final factor = next == 'in' ? 1 / 2.54 : 2.54;
    for (final field in [_height,_chest,_waist,_hips,_shoulder,_sleeve,_length,_garmentChest,_garmentWaist,_garmentHips,_garmentShoulder,_garmentSleeve,_garmentLength]) {
      final value = _number(field);
      if (value != null) field.text = (value * factor).toStringAsFixed(1);
    }
    setState(() => _unit = next);
  }

  Future<void> _publish() async {
    if (_name.text.trim().isEmpty || _image == null || _number(_price) == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a garment name, a product photo and a valid price.')));
      return;
    }
    final modelMeasurements = <String, double>{};
    for (final entry in {
      'height':_height,'chest':_chest,'waist':_waist,'hips':_hips,
      'shoulder':_shoulder,'armLength':_sleeve,'inseam':_length,
    }.entries) {
      final value = _number(entry.value);
      if (value == null || value <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Enter a valid ${entry.key} measurement.')));
        return;
      }
      modelMeasurements[entry.key] = value;
    }
    final garmentMeasurements = <String, double>{};
    for (final entry in {
      'chestOrBust':_garmentChest,'waist':_garmentWaist,'hipOrSeat':_garmentHips,
      'shoulder':_garmentShoulder,'sleeveLength':_garmentSleeve,'garmentLength':_garmentLength,
    }.entries) {
      final value = _number(entry.value);
      if (value == null || value <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Enter a valid finished garment measurement for ' + entry.key + '.')));
        return;
      }
      garmentMeasurements[entry.key] = value;
    }
    if (_number(_price)! <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Price must be greater than zero.')),
      );
      return;
    }
    setState(() => _saving = true);
    Reference? uploadedImageRef;
    try {
      final db = FirebaseFirestore.instance;
      final doc = db.collection('tailor_products').doc();
      final selectedImage = _image!;
      final bytes = await selectedImage.readAsBytes();
      final fileName = selectedImage.name;
      final extension = fileName.contains('.')
          ? fileName.split('.').last.toLowerCase()
          : 'jpg';
      final mimeType = selectedImage.mimeType ??
          (extension == 'png'
              ? 'image/png'
              : extension == 'webp'
                  ? 'image/webp'
                  : extension == 'heic' || extension == 'heif'
                      ? 'image/heic'
                      : 'image/jpeg');
      uploadedImageRef = FirebaseStorage.instance.ref(
        'users/${widget.uid}/garments/${doc.id}/main.$extension',
      );
      await uploadedImageRef!.putData(
        bytes,
        SettableMetadata(contentType: mimeType),
      );
      final imageUrl = await uploadedImageRef!.getDownloadURL();
      await doc.set({
        'id':doc.id,'ownerUid':widget.uid,'name':_name.text.trim(),'category':_category.text.trim(),
        'description':_description.text.trim(),'imageUrl':imageUrl,'price':_number(_price),
        'sizeLabel':_sizeLabel.text.trim(),'unit':_unit,
        'sizeMeasurements':garmentMeasurements,
        'modelMeasurements':modelMeasurements,
        'displayModel':{'presentation':_presentation,...modelMeasurements,'quality':_modelQuality},
        'isActive':true,'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      _name.clear(); _description.clear(); _price.clear(); setState(() => _image = null);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your garment has been saved to your catalogue.')));
    } catch (e) {
      if (uploadedImageRef != null) {
        try {
          await uploadedImageRef!.delete();
        } catch (_) {
          // The upload may not have completed; preserve the original save error.
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save this piece: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteProduct(
    DocumentReference<Map<String, dynamic>> productRef,
    Map<String, dynamic> product,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this garment?'),
        content: Text('“${product['name'] ?? 'Untitled'}” will be removed from your catalogue.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await productRef.delete();
      final imageUrl = product['imageUrl']?.toString() ?? '';
      if (imageUrl.isNotEmpty) {
        try {
          await FirebaseStorage.instance.refFromURL(imageUrl).delete();
        } catch (_) {
          // Catalogue deletion should still complete if an old image is already missing.
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Garment removed from your catalogue.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete this garment: $error')),
        );
      }
    }
  }

  Future<void> _editProduct(
    DocumentReference<Map<String, dynamic>> productRef,
    Map<String, dynamic> product,
  ) async {
    final name = TextEditingController(text: product['name']?.toString() ?? '');
    final category = TextEditingController(text: product['category']?.toString() ?? 'Native');
    final description = TextEditingController(text: product['description']?.toString() ?? '');
    final price = TextEditingController(text: product['price']?.toString() ?? '');
    final sizeLabel = TextEditingController(text: product['sizeLabel']?.toString() ?? '');
    final rawMeasurements = Map<String, dynamic>.from(product['sizeMeasurements'] as Map? ?? {});
    final measurementFields = <String, TextEditingController>{
      for (final entry in rawMeasurements.entries)
        entry.key: TextEditingController(text: entry.value.toString()),
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit garment details'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Garment name')),
          TextField(controller: category, decoration: const InputDecoration(labelText: 'Category')),
          TextField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
          TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price (NGN)')),
          TextField(controller: sizeLabel, decoration: const InputDecoration(labelText: 'Size label')),
          const SizedBox(height: 12),
          const Align(alignment: Alignment.centerLeft, child: Text('Finished garment measurements', style: TextStyle(fontWeight: FontWeight.w800))),
          ...measurementFields.entries.map((entry) => TextField(
            controller: entry.value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: entry.key),
          )),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save changes')),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final amount = double.tryParse(price.text.trim());
      final dimensions = <String, double>{};
      var valid = amount != null && amount > 0 && name.text.trim().isNotEmpty;
      for (final entry in measurementFields.entries) {
        final value = double.tryParse(entry.value.text.trim());
        if (value == null || value <= 0) {
          valid = false;
          break;
        }
        dimensions[entry.key] = value;
      }
      if (!valid) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check the garment name, price and all finished dimensions.')));
      } else {
        try {
          await productRef.update({
            'name': name.text.trim(),
            'category': category.text.trim(),
            'description': description.text.trim(),
            'price': amount,
            'sizeLabel': sizeLabel.text.trim(),
            'sizeMeasurements': dimensions,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Garment details updated.')));
        } catch (error) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update this garment: $error')));
        }
      }
    }
    for (final controller in [name, category, description, price, sizeLabel, ...measurementFields.values]) {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Your finished pieces', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _studioInk)),
    const SizedBox(height: 5),
    const Text('Upload a real garment photo, define its intended fit and save the actual size measurements.', style: TextStyle(color: _studioMuted, fontSize: 12, height: 1.5)),
    const SizedBox(height: 16),
    InkWell(onTap: _pickImage, borderRadius: BorderRadius.circular(20), child: Container(
      height: 190, width: double.infinity,
      decoration: BoxDecoration(color: const Color(0xFF33253D), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppConstants.border, width: 2)),
      child: _image == null ? const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.add_photo_alternate_outlined, size: 35, color: _studioPlum),
        SizedBox(height: 8), Text('Add garment photo', style: TextStyle(fontWeight: FontWeight.w800)),
        SizedBox(height: 4), Text('Choose a clear front-facing product image', style: TextStyle(color: _studioMuted, fontSize: 11)),
      ]) : FutureBuilder<Uint8List>(future: _image!.readAsBytes(), builder: (context, snap) => snap.hasData ? ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.memory(snap.data!, fit: BoxFit.contain)) : const Center(child: CircularProgressIndicator())),
    )),
    const SizedBox(height: 16),
    _field('Garment name',_name,'e.g. Tailored senator set'),
    DropdownButtonFormField<String>(
      value:_category.text,
      decoration:InputDecoration(labelText:'Garment category',filled:true,fillColor:AppConstants.elevatedSurface,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14))),
      items:const ['Native','Ankara','Suit','Dress','Thobe','Aso-ebi','Casual'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
      onChanged:(value){if(value!=null){_category.text=value;setState((){});}},
    ),
    const SizedBox(height:12),
    _field('Description',_description,'Fabric, finish, construction details',maxLines:3),
    _field('Price (NGN)',_price,'Enter your selling price',keyboard: TextInputType.number),
    const SizedBox(height: 14),
    Row(children: [const Expanded(child: Text('Size chart / pattern measurements',style:TextStyle(fontWeight:FontWeight.w900,fontSize:16))),_unitPicker(_unit,_setUnit)]),
    const SizedBox(height: 6),
    _field('Size label',_sizeLabel,'e.g. Size 7 · Male'),
    const Text('Enter the finished garment dimensions or your chosen pattern specification. Keep the measurement unit consistent.',style:TextStyle(color:_studioMuted,fontSize:11,height:1.45)),
    const SizedBox(height: 10),
    const Text('Display model body measurements',style:TextStyle(fontSize:16,fontWeight:FontWeight.w900)),
    const SizedBox(height:5),
    const Text('These dimensions shape the model wearing your piece. Enter the body measurements of the intended wearer, not the garment itself.',style:TextStyle(color:_studioMuted,fontSize:11,height:1.45)),
    const SizedBox(height:10),
    _measurementGrid([
      ('Model height',_height),('Body chest / bust',_chest),('Body waist',_waist),('Body hips',_hips),('Body shoulder width',_shoulder),('Arm length',_sleeve),('Inseam',_length),
    ], onChanged: (_) => setState(() {})),
    const SizedBox(height:18),
    const Text('Finished garment measurements',style:TextStyle(fontSize:16,fontWeight:FontWeight.w900)),
    const SizedBox(height:5),
    const Text('These are the actual dimensions of the finished piece or pattern specification for the selected size.',style:TextStyle(color:_studioMuted,fontSize:11,height:1.45)),
    const SizedBox(height:10),
    _measurementGrid([
      ('Garment chest / bust',_garmentChest),('Garment waist',_garmentWaist),('Garment hip / seat',_garmentHips),('Garment shoulder',_garmentShoulder),('Sleeve length',_garmentSleeve),('Garment length',_garmentLength),
    ]),
    const SizedBox(height:18),
    const Text('Display model settings',style:TextStyle(fontSize:16,fontWeight:FontWeight.w900)),
    const SizedBox(height: 5),
    const Text('Choose the model proportions that best represent the intended wearer. These settings are saved with the product; they do not automatically generate a physically accurate garment simulation.',style:TextStyle(color:_studioMuted,fontSize:11,height:1.45)),
    const SizedBox(height: 10),
    DropdownButtonFormField<String>(value:_presentation,decoration:const InputDecoration(labelText:'Model presentation'),items:const [DropdownMenuItem(value:'Masculine',child:Text('Masculine')),DropdownMenuItem(value:'Feminine',child:Text('Feminine'))],onChanged:(v)=>setState(()=>_presentation=v??_presentation)),
    const SizedBox(height:10),
    DropdownButtonFormField<String>(value:_modelQuality,decoration:const InputDecoration(labelText:'Preview quality preference'),items:const [DropdownMenuItem(value:'Performance',child:Text('Performance')),DropdownMenuItem(value:'Balanced',child:Text('Balanced')),DropdownMenuItem(value:'High detail',child:Text('High detail'))],onChanged:(v)=>setState(()=>_modelQuality=v??_modelQuality)),
    const SizedBox(height:14),
    const Text('3D display model preview',style:TextStyle(fontSize:16,fontWeight:FontWeight.w900)),
    const SizedBox(height:5),
    const Text('The preview loads the closest supported Ara outfit preset. It is useful for a first visual direction, not an exact rendering of your uploaded garment or the entered pattern dimensions.',style:TextStyle(color:_studioMuted,fontSize:11,height:1.45)),
    const SizedBox(height:8),
    Avatar3DViewer(
      outfit:_outfitPreset,
      height:500,
      modelPresentation:_presentation,
      modelMeasurements:{
        'height':(_number(_height) ?? 175) * (_unit == 'in' ? 2.54 : 1),
        'bust':(_number(_chest) ?? 96) * (_unit == 'in' ? 2.54 : 1),
        'waist':(_number(_waist) ?? 82) * (_unit == 'in' ? 2.54 : 1),
        'hips':(_number(_hips) ?? 98) * (_unit == 'in' ? 2.54 : 1),
        'shoulders':(_number(_shoulder) ?? 44) * (_unit == 'in' ? 2.54 : 1),
        'armLength':(_number(_sleeve) ?? 62) * (_unit == 'in' ? 2.54 : 1),
        'inseam':(_number(_length) ?? 78) * (_unit == 'in' ? 2.54 : 1),
      },
    ),
    const SizedBox(height:18),
    SizedBox(width:double.infinity,height:54,child:FilledButton.icon(onPressed:_saving?null:_publish,icon:_saving?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.cloud_upload_outlined),label:Text(_saving?'Saving piece...':'Save garment to my catalogue'))),
    const SizedBox(height:24),
    const Text('Your saved catalogue',style:TextStyle(fontSize:17,fontWeight:FontWeight.w900)),
    const SizedBox(height:10),
    StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('tailor_products').where('ownerUid',isEqualTo:widget.uid).snapshots(),builder:(context,snapshot){
      if(snapshot.hasError)return const Text('Could not load your catalogue.');
      if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
      if(snapshot.data!.docs.isEmpty)return const Text('Your uploaded pieces will appear here.');
      return Column(children:snapshot.data!.docs.map((d){final m=d.data();return ListTile(contentPadding:EdgeInsets.zero,leading:ClipRRect(borderRadius:BorderRadius.circular(10),child:Image.network(m['imageUrl']??'',width:54,height:60,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Icon(Icons.checkroom))),title:Text(m['name']??'Untitled',style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('${m['sizeLabel']??''} · ${m['unit']??'cm'}'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[Text('₦${m['price']??''}'),IconButton(tooltip:'Edit garment',onPressed:()=>_editProduct(d.reference,m),icon:const Icon(Icons.edit_outlined,size:18)),IconButton(tooltip:'Delete garment',onPressed:()=>_deleteProduct(d.reference,m),icon:const Icon(Icons.delete_outline,size:19))]));}).toList());
    }),
  ]);
}

class _SketchbookSection extends StatefulWidget {
  const _SketchbookSection({required this.uid});
  final String uid;
  @override State<_SketchbookSection> createState()=>_SketchbookSectionState();
}
class _SketchbookSectionState extends State<_SketchbookSection>{
  final List<List<Offset>> _strokes=[];
  final List<int> _strokeColors=[];
  List<Offset> _active=[];
  Color _ink=const Color(0xFF21152A);
  double _width=3;
  bool _saving=false;

  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Sketch your next idea.',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900,color:_studioInk)),
    const SizedBox(height:5),
    const Text('A simple freehand design pad. Your saved sketches stay private in your account.',style:TextStyle(color:_studioMuted,fontSize:12,height:1.5)),
    const SizedBox(height:14),
    Row(children:[
      _toolColor(const Color(0xFFF7F0E6)),_toolColor(const Color(0xFFD9B86C)),_toolColor(const Color(0xFF8A5AA8)),_toolColor(const Color(0xFF287A70)),
      const Spacer(),
      IconButton(onPressed:()=>setState(() { _strokes.clear(); _strokeColors.clear(); _active.clear(); }),icon:const Icon(Icons.delete_outline)),
      IconButton(onPressed:()=>setState(() { if(_strokes.isNotEmpty) { _strokes.removeLast(); if(_strokeColors.isNotEmpty) _strokeColors.removeLast(); } }),icon:const Icon(Icons.undo)),
    ]),
    Container(height:380,width:double.infinity,decoration:BoxDecoration(color:const Color(0xFFF4EFE8),borderRadius:BorderRadius.circular(18),border:Border.all(color:AppConstants.border)),child:GestureDetector(
      onPanStart:(d)=>setState(()=>_active=[d.localPosition]),
      onPanUpdate:(d)=>setState(()=>_active.add(d.localPosition)),
      onPanEnd:(d)=>setState(() { _strokes.add(List.of(_active)); _strokeColors.add(_ink.value); _active=[]; }),
      child:CustomPaint(painter:_SketchPainter(strokes:_strokes,strokeColors:_strokeColors,active:_active,color:_ink,strokeWidth:_width),size:Size.infinite),
    )),
    const SizedBox(height:12),
    SizedBox(width:double.infinity,height:52,child:FilledButton.icon(onPressed:_saving||(_strokes.isEmpty&&_active.isEmpty)?null:_save,icon:_saving?const SizedBox(width:17,height:17,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.bookmark_add_outlined),label:Text(_saving?'Saving sketch...':'Save to sketchbook'))),
    const SizedBox(height:20),
    const Text('Saved designs',style:TextStyle(fontSize:17,fontWeight:FontWeight.w900)),
    const SizedBox(height:8),
    StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('users').doc(widget.uid).collection('design_sketches').orderBy('createdAt',descending:true).snapshots(),builder:(context,snapshot){
      if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
      if(snapshot.data!.docs.isEmpty)return const Text('Your saved design ideas will appear here.');
      return Column(children:snapshot.data!.docs.map((doc){final data=doc.data();return ListTile(
        onTap:(){
          final raw=List<dynamic>.from(data['strokes'] as List? ?? []);
          final restored=raw.map((stroke){
            final points=List<dynamic>.from(stroke as List);
            return points.map((point){final p=Map<String,dynamic>.from(point as Map);return Offset((p['x'] as num).toDouble(),(p['y'] as num).toDouble());}).toList();
          }).toList();
          final savedColors = List<dynamic>.from(data['strokeColors'] as List? ?? []);
          setState(() {
            _strokes..clear()..addAll(restored);
            _strokeColors
              ..clear()
              ..addAll(List<int>.generate(
                restored.length,
                (index) => index < savedColors.length && savedColors[index] is num
                    ? (savedColors[index] as num).toInt()
                    : const Color(0xFFF7F0E6).value,
              ));
          });
        },
        leading:const CircleAvatar(backgroundColor:Color(0xFF3A2948),child:Icon(Icons.draw_outlined,color:_studioPlum)),
        title:Text(data['title']??'Untitled sketch'),
        subtitle:Text('${(data['strokes'] as List? ?? []).length} strokes · Tap to reopen'),
        trailing:Wrap(spacing:0,children:[IconButton(tooltip:'Rename sketch',icon:const Icon(Icons.edit_outlined),onPressed:()=>_renameSketch(doc.reference,(data['title']??'Untitled sketch').toString())),IconButton(tooltip:'Delete sketch',icon:const Icon(Icons.delete_outline),onPressed:()=>doc.reference.delete())]));}).toList());
    }),
  ]);
  Future<void> _renameSketch(DocumentReference<Map<String, dynamic>> ref, String currentTitle) async {
    final title = TextEditingController(text: currentTitle);
    final next = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename sketch'),
        content: TextField(controller: title, autofocus: true, maxLength: 80, decoration: const InputDecoration(labelText: 'Sketch title')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, title.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    title.dispose();
    if (next == null || next.isEmpty) return;
    try {
      await ref.update({'title': next, 'updatedAt': FieldValue.serverTimestamp()});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sketch title updated.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not rename this sketch.')));
    }
  }

  Widget _toolColor(Color c)=>Padding(padding:const EdgeInsets.only(right:8),child:InkWell(onTap:()=>setState(()=>_ink=c),child:Container(width:30,height:30,decoration:BoxDecoration(color:c,shape:BoxShape.circle,border:Border.all(color:_ink==c?Colors.black:Colors.white,width:_ink==c?3:1)))));
  Future<void> _save()async{
    setState(()=>_saving=true);
    try{
      final allStrokes = [..._strokes, ...(_active.isNotEmpty ? [_active] : [])];
      final strokeColors = [
        ..._strokeColors,
        if (_active.isNotEmpty) _ink.value,
      ];
      final strokes = allStrokes
          .map((stroke) => stroke.map((p) => {'x': p.dx, 'y': p.dy}).toList())
          .toList();
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).collection('design_sketches').add({
        'title': 'Design ${DateTime.now().toLocal().toString().substring(0,16)}',
        'strokes': strokes,
        'strokeColors': strokeColors,
        'canvasWidth': MediaQuery.sizeOf(context).width - 44,
        'canvasHeight': 380,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if(mounted){setState(() { _strokes.clear(); _strokeColors.clear(); _active.clear(); });ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Sketch saved privately.')));}
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save sketch: $e')));}
    finally{if(mounted)setState(()=>_saving=false);}
  }
}
class _SketchPainter extends CustomPainter{
  _SketchPainter({required this.strokes,required this.strokeColors,required this.active,required this.color,required this.strokeWidth});
  final List<List<Offset>> strokes;
  final List<int> strokeColors;
  final List<Offset> active;
  final Color color;
  final double strokeWidth;

  void _drawStroke(Canvas canvas, List<Offset> stroke, Color strokeColor) {
    if (stroke.isEmpty) return;
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
    for (final point in stroke.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (var index = 0; index < strokes.length; index++) {
      final strokeColor = index < strokeColors.length
          ? Color(strokeColors[index])
          : color;
      _drawStroke(canvas, strokes[index], strokeColor);
    }
    _drawStroke(canvas, active, color);
  }

  @override
  bool shouldRepaint(covariant _SketchPainter old) => true;
}

class _ClientBookSection extends StatefulWidget{
  const _ClientBookSection({required this.uid});final String uid;
  @override State<_ClientBookSection> createState()=>_ClientBookSectionState();
}
class _ClientBookSectionState extends State<_ClientBookSection>{
  final _name=TextEditingController(),_phone=TextEditingController(),_notes=TextEditingController();
  final _bust=TextEditingController(),_waist=TextEditingController(),_hips=TextEditingController(),_shoulder=TextEditingController(),_sleeve=TextEditingController(),_inseam=TextEditingController();
  String _unit='cm';bool _saving=false;bool _clientConsent=false;
  void _setUnit(String next){if(next==_unit)return;final factor=next=='in'?1/2.54:2.54;for(final field in [_bust,_waist,_hips,_shoulder,_sleeve,_inseam]){final value=double.tryParse(field.text.trim());if(value!=null)field.text=(value*factor).toStringAsFixed(1);}setState(()=>_unit=next);}
  @override void dispose(){for(final c in [_name,_phone,_notes,_bust,_waist,_hips,_shoulder,_sleeve,_inseam]){c.dispose();}super.dispose();}
  Future<void> _save()async{
    if(_name.text.trim().isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter your client’s name.')));return;}
    if(!_clientConsent){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Confirm that your client has agreed to have these measurements stored.')));return;}
    final fields={'bust':_bust,'waist':_waist,'hips':_hips,'shoulder':_shoulder,'sleeve':_sleeve,'inseam':_inseam};
    final values=<String,double>{};
    for(final e in fields.entries){if(e.value.text.trim().isNotEmpty){final n=double.tryParse(e.value.text.trim());if(n==null||n<=0){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Check the ${e.key} measurement.')));return;}values[e.key]=n;}}
    setState(()=>_saving=true);
    try{
      await FirebaseFirestore.instance.collection('users').doc(widget.uid).collection('client_book').add({'name':_name.text.trim(),'phone':_phone.text.trim(),'notes':_notes.text.trim(),'unit':_unit,'measurements':values,'clientConsentConfirmed':true,'consentConfirmedAt':FieldValue.serverTimestamp(),'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
      _name.clear();_phone.clear();_notes.clear();_clientConsent=false;for(final c in fields.values){c.clear();}
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Client record saved privately.')));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Could not save client: $e')));}
    finally{if(mounted)setState(()=>_saving=false);}
  }
  Future<void> _editClient(DocumentReference<Map<String, dynamic>> ref, Map<String, dynamic> client) async {
    final name = TextEditingController(text: client['name']?.toString() ?? '');
    final phone = TextEditingController(text: client['phone']?.toString() ?? '');
    final notes = TextEditingController(text: client['notes']?.toString() ?? '');
    final unit = client['unit']?.toString() ?? 'cm';
    final raw = Map<String, dynamic>.from(client['measurements'] as Map? ?? {});
    final fields = <String, TextEditingController>{
      for (final key in ['bust', 'waist', 'hips', 'shoulder', 'sleeve', 'inseam'])
        key: TextEditingController(text: raw[key]?.toString() ?? ''),
    };
    var consent = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: const Text('Edit client record'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Client name')),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone')),
          TextField(controller: notes, maxLines: 3, decoration: const InputDecoration(labelText: 'Fitting notes')),
          const SizedBox(height: 10),
          ...fields.entries.map((entry) => TextField(
            controller: entry.value,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: '${entry.key} ($unit)'),
          )),
          CheckboxListTile(
            value: consent,
            onChanged: (value) => setDialogState(() => consent = value ?? false),
            contentPadding: EdgeInsets.zero,
            title: const Text('My client has consented to these updated details.', style: TextStyle(fontSize: 11)),
          ),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: consent ? () => Navigator.pop(dialogContext, true) : null, child: const Text('Save changes')),
        ],
      )),
    );
    if (confirmed == true && mounted) {
      final values = <String, double>{};
      var valid = name.text.trim().isNotEmpty;
      for (final entry in fields.entries) {
        if (entry.value.text.trim().isEmpty) continue;
        final value = double.tryParse(entry.value.text.trim());
        if (value == null || value <= 0) {
          valid = false;
          break;
        }
        values[entry.key] = value;
      }
      if (!valid) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Check the client name and measurement values.')));
      } else {
        try {
          await ref.update({
            'name': name.text.trim(),
            'phone': phone.text.trim(),
            'notes': notes.text.trim(),
            'measurements': values,
            'clientConsentConfirmed': true,
            'consentConfirmedAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Client record updated.')));
        } catch (error) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update this client: $error')));
        }
      }
    }
    for (final controller in [name, phone, notes, ...fields.values]) {
      controller.dispose();
    }
  }

  @override Widget build(BuildContext context)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('Your private client book',style:TextStyle(fontSize:20,fontWeight:FontWeight.w900)),
    const SizedBox(height:5),const Text('Keep measurements and fitting notes organised. Client records are private to your tailor account.',style:TextStyle(color:_studioMuted,fontSize:12,height:1.5)),
    const SizedBox(height:15),
    _field('Client name',_name,'Full name'),_field('Phone (optional)',_phone,'Contact number',keyboard:TextInputType.phone),
    Row(children:[const Expanded(child:Text('Measurements',style:TextStyle(fontWeight:FontWeight.w900))),_unitPicker(_unit,_setUnit)]),
    _measurementGrid([('Bust / chest',_bust),('Waist',_waist),('Hips',_hips),('Shoulder',_shoulder),('Sleeve',_sleeve),('Inseam',_inseam)]),
    _field('Fitting notes',_notes,'Fabric preferences, alterations, due dates...',maxLines:3),
    CheckboxListTile(
      value:_clientConsent,
      onChanged:(value)=>setState(()=>_clientConsent=value??false),
      contentPadding:EdgeInsets.zero,
      controlAffinity:ListTileControlAffinity.leading,
      title:const Text('My client has agreed to let me store these measurements in FitCheck.',style:TextStyle(fontSize:11,height:1.4)),
    ),
    SizedBox(width:double.infinity,height:52,child:FilledButton(onPressed:_saving?null:_save,child:Text(_saving?'Saving...':'Save client record'))),
    const SizedBox(height:20),const Text('Saved clients',style:TextStyle(fontSize:17,fontWeight:FontWeight.w900)),
    StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream:FirebaseFirestore.instance.collection('users').doc(widget.uid).collection('client_book').orderBy('name').snapshots(),builder:(context,snapshot){
      if(!snapshot.hasData)return const Center(child:CircularProgressIndicator());
      if(snapshot.data!.docs.isEmpty)return const Padding(padding:EdgeInsets.all(12),child:Text('No client records yet.'));
      return Column(children:snapshot.data!.docs.map((d){final m=d.data();final measurements=Map<String,dynamic>.from(m['measurements']??{});return Card(color:AppConstants.surface,child:ExpansionTile(title:Text(m['name']??'Client',style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('${m['phone']??''} · ${measurements.length} measurements'),children:[Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(measurements.entries.map((e)=>'${e.key}: ${e.value} ${m['unit']??'cm'}').join('   •   ')),if((m['notes']??'').toString().isNotEmpty)Text('Notes: ${m['notes']}'),Align(alignment:Alignment.centerRight,child:Wrap(spacing:4,children:[TextButton.icon(onPressed:()=>_editClient(d.reference,m),icon:const Icon(Icons.edit_outlined),label:const Text('Edit')),TextButton.icon(onPressed:()=>d.reference.delete(),icon:const Icon(Icons.delete_outline),label:const Text('Delete'))]))]))]));}).toList());
    }),
  ]);
}

class _StudioPage extends StatelessWidget{
  const _StudioPage({required this.title,required this.subtitle,required this.child});final String title,subtitle;final Widget child;
  @override Widget build(BuildContext context)=>Scaffold(body:SafeArea(child:Padding(padding:const EdgeInsets.all(22),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:28,fontWeight:FontWeight.w900)),Text(subtitle),const SizedBox(height:20),Expanded(child:child)]))));
}
class _MetricCard extends StatelessWidget{
  const _MetricCard({required this.label,required this.value,required this.icon});final String label,value;final IconData icon;
  @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:AppConstants.surface,borderRadius:BorderRadius.circular(18),border:Border.all(color:AppConstants.border)),child:Row(children:[Icon(icon,color:_studioPlum),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(value,style:const TextStyle(fontSize:21,fontWeight:FontWeight.w900)),Text(label,style:const TextStyle(fontSize:10,color:_studioMuted))]))]));
}
class _StudioFeature extends StatelessWidget{
  const _StudioFeature({required this.icon,required this.title,required this.detail,required this.onTap});final IconData icon;final String title,detail;final VoidCallback onTap;
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:10),child:Material(color:AppConstants.surface,borderRadius:BorderRadius.circular(18),child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(18),child:Padding(padding:const EdgeInsets.all(15),child:Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:const Color(0xFF3A2948),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:_studioPlum)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.w800)),const SizedBox(height:4),Text(detail,style:const TextStyle(fontSize:11,color:_studioMuted,height:1.4))])),const Icon(Icons.chevron_right_rounded)])))));
}
class _StudioAction extends StatelessWidget{
  const _StudioAction(this.label,this.icon,this.onTap);final String label;final IconData icon;final VoidCallback onTap;
  @override Widget build(BuildContext context)=>OutlinedButton.icon(onPressed:onTap,icon:Icon(icon,size:16),label:Text(label),style:OutlinedButton.styleFrom(foregroundColor:AppConstants.primaryText,side:BorderSide(color:AppConstants.border)));
}
Widget _field(String label,TextEditingController controller,String hint,{int maxLines=1,TextInputType? keyboard})=>Padding(padding:const EdgeInsets.only(bottom:11),child:TextField(controller:controller,maxLines:maxLines,keyboardType:keyboard,decoration:InputDecoration(labelText:label,hintText:hint,filled:true,fillColor:AppConstants.elevatedSurface,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFF403249))),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:const BorderSide(color:Color(0xFF403249))))));
Widget _unitPicker(String unit,ValueChanged<String> onChanged)=>SegmentedButton<String>(segments:const [ButtonSegment(value:'cm',label:Text('CM')),ButtonSegment(value:'in',label:Text('IN'))],selected:{unit},onSelectionChanged:(v)=>onChanged(v.first));
Widget _measurementGrid(List<(String,TextEditingController)> fields,{ValueChanged<String>? onChanged})=>GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,childAspectRatio:2.4,crossAxisSpacing:10,mainAxisSpacing:0,children:fields.map((f)=>TextField(controller:f.$2,onChanged:onChanged,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:InputDecoration(labelText:f.$1,border:const UnderlineInputBorder()))).toList());
