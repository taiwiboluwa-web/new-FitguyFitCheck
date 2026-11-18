import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import 'marketplace_checkout_screen.dart';
import 'marketplace_models.dart';
import 'marketplace_try_on_screen.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});
  @override State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  int section = 0;
  String query = '';
  String category = 'All';
  final search = TextEditingController();
  static const outfits = ['All', 'Ankara', 'Lace', 'Asoebi', 'Agbada', 'Corporate'];
  static const assets = ['All', 'Fabrics', 'Sewing Machines', 'Threads & Needles', 'Mannequins', 'Accessories'];
  List<String> get categories => section == 0 ? outfits : assets;
  String money(int value) => NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0).format(value);

  @override void dispose() { search.dispose(); super.dispose(); }

  bool matches(String title, String cat, String vendor) {
    final q = query.trim().toLowerCase();
    return (category == 'All' || cat.toLowerCase() == category.toLowerCase()) &&
      (q.isEmpty || title.toLowerCase().contains(q) || cat.toLowerCase().contains(q) || vendor.toLowerCase().contains(q));
  }

  void _checkout({required String type, required String id, required String title, required String seller, required int price, required int quantity, required String image}) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => MarketplaceCheckoutScreen(
      itemType: type, itemId: id, title: title, sellerName: seller,
      unitPriceNGN: price, quantity: quantity, imageUrl: image,
    )));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppConstants.background,
    body: SafeArea(child: CustomScrollView(slivers: [
      SliverPadding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 32), sliver: SliverList.list(children: [
        Row(children: [
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('FITCHECK MARKETPLACE', style: TextStyle(fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w900, color: AppConstants.primary)),
            SizedBox(height: 8),
            Text('Find your next fit.', style: TextStyle(fontSize: 29, height: 1.08, letterSpacing: -1, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
            SizedBox(height: 6),
            Text('Made-to-measure fashion and the tools behind it.', style: TextStyle(fontSize: 12, color: AppConstants.muted)),
          ])),
          Container(width: 46, height: 46, decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(15), border: Border.all(color: AppConstants.border)), child: const Icon(Icons.shopping_bag_outlined, color: AppConstants.primary)),
        ]),
        const SizedBox(height: 22),
        _switcher(),
        const SizedBox(height: 15),
        TextField(controller: search, onChanged: (value) => setState(() => query = value), decoration: InputDecoration(
          hintText: section == 0 ? 'Search outfits, styles or designers' : 'Search fabrics, tools or supplies',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: query.isEmpty ? null : IconButton(onPressed: () { search.clear(); setState(() => query = ''); }, icon: const Icon(Icons.close_rounded)),
        )),
        const SizedBox(height: 13),
        SizedBox(height: 40, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => ChoiceChip(
            label: Text(categories[i]), selected: category == categories[i],
            onSelected: (_) => setState(() => category = categories[i]), showCheckmark: false,
            labelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: category == categories[i] ? Colors.white : AppConstants.muted),
            selectedColor: AppConstants.primary, backgroundColor: AppConstants.surface,
            side: BorderSide(color: category == categories[i] ? AppConstants.primary : AppConstants.border),
          ),
        )),
        const SizedBox(height: 21),
        Text(section == 0 ? 'Custom outfits' : 'Tailoring supplies & assets', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
        const SizedBox(height: 13),
        if (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null)
          const _Notice('Sign in to browse listings and use your saved fit profile.')
        else if (section == 0) _outfitListings() else _assetListings(),
      ])),
    ])),
  );

  Widget _switcher() => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: const Color(0xFFECE5E0), borderRadius: BorderRadius.circular(17)),
    child: Row(children: [
      Expanded(child: _switchButton('Custom Outfits', 0, Icons.checkroom_rounded)),
      Expanded(child: _switchButton('Tailoring Supplies & Assets', 1, Icons.content_cut_rounded)),
    ]),
  );

  Widget _switchButton(String title, int index, IconData icon) {
    final selected = section == index;
    return Semantics(button: true, selected: selected, label: title, child: InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: () => setState(() { section = index; category = 'All'; query = ''; search.clear(); }),
      child: AnimatedContainer(duration: const Duration(milliseconds: 180), constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(color: selected ? AppConstants.surface : Colors.transparent, borderRadius: BorderRadius.circular(13)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 15, color: selected ? AppConstants.primary : AppConstants.muted),
          const SizedBox(width: 6),
          Flexible(child: Text(title, textAlign: TextAlign.center, maxLines: 2, style: TextStyle(fontSize: 10, height: 1.2, fontWeight: FontWeight.w900, color: selected ? AppConstants.primaryText : AppConstants.muted))),
        ]),
      ),
    ));
  }

  Widget _outfitListings() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('outfits').where('isActive', isEqualTo: true).snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return const _Notice('Outfits could not be loaded. Please try again.');
      if (snapshot.connectionState == ConnectionState.waiting) return const _Loading();
      final items = snapshot.data!.docs.map(OutfitListing.fromDocument).where((x) => matches(x.title, x.category, x.vendorName)).toList();
      if (items.isEmpty) return const _Notice('No outfits match these filters. New designer pieces will appear here as they are published.');
      return LayoutBuilder(builder: (context, box) {
        final cols = box.maxWidth >= 700 ? 3 : box.maxWidth >= 480 ? 2 : 1;
        return GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, crossAxisSpacing: 13, mainAxisSpacing: 13, mainAxisExtent: cols == 1 ? 390 : 390),
          itemBuilder: (_, i) {
            final item = items[i];
            return _ProductCard(
              image: item.garmentImageUrl, category: item.category, title: item.title,
              vendor: item.vendorName, price: money(item.priceNGN), rating: item.vendorRating,
              footer: item.productionDays.toString() + ' day production',
              onTryOn: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MarketplaceTryOnScreen(
                outfitId: item.id, title: item.title, garmentImageUrl: item.garmentImageUrl,
              ))),
              onOrder: () => _checkout(type: 'outfit', id: item.id, title: item.title, seller: item.vendorName, price: item.priceNGN, quantity: 1, image: item.garmentImageUrl),
            );
          });
      });
    },
  );

  Widget _assetListings() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('tailoring_assets').where('isActive', isEqualTo: true).snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) return const _Notice('Supplies could not be loaded. Please try again.');
      if (snapshot.connectionState == ConnectionState.waiting) return const _Loading();
      final items = snapshot.data!.docs.map(TailoringAssetListing.fromDocument).where((x) => matches(x.title, x.category, x.vendorName)).toList();
      if (items.isEmpty) return const _Notice('No supplies match these filters. Supplier listings will appear here when published.');
      return LayoutBuilder(builder: (context, box) {
        final cols = box.maxWidth >= 700 ? 3 : box.maxWidth >= 480 ? 2 : 1;
        return GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, crossAxisSpacing: 13, mainAxisSpacing: 13, mainAxisExtent: cols == 1 ? 370 : 370),
          itemBuilder: (_, i) {
            final item = items[i];
            return _AssetProductCard(item: item, price: money(item.priceNGN),
              onBuy: (qty) => _checkout(type: 'asset', id: item.id, title: item.title, seller: item.vendorName, price: item.priceNGN, quantity: qty, image: item.imageUrl));
          });
      });
    },
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.image, required this.category, required this.title, required this.vendor, required this.price, required this.rating, required this.footer, required this.onTryOn, required this.onOrder});
  final String image, category, title, vendor, price, footer;
  final double rating;
  final VoidCallback onTryOn, onOrder;
  @override Widget build(BuildContext context) => _CardFrame(image: image, category: category, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
    const SizedBox(height: 4), Text(vendor, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: AppConstants.muted)),
    const SizedBox(height: 7), Row(children: [
      const Icon(Icons.star_rounded, size: 15, color: AppConstants.gold),
      Text(rating > 0 ? ' ' + rating.toStringAsFixed(1) : ' New designer', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
      const Spacer(), Text(footer, style: const TextStyle(fontSize: 9, color: AppConstants.muted)),
    ]),
    const Spacer(), Text(price, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppConstants.primary)),
    const SizedBox(height: 9),
    Row(children: [
      Expanded(child: OutlinedButton(onPressed: onTryOn, child: const Text('Virtual Try-On', style: TextStyle(fontSize: 10)))),
      const SizedBox(width: 7),
      Expanded(child: FilledButton(onPressed: onOrder, child: const Text('Book & Order', style: TextStyle(fontSize: 10)))),
    ]),
  ]));
}

class _AssetProductCard extends StatefulWidget {
  const _AssetProductCard({required this.item, required this.price, required this.onBuy});
  final TailoringAssetListing item;
  final String price;
  final ValueChanged<int> onBuy;
  @override State<_AssetProductCard> createState() => _AssetProductCardState();
}
class _AssetProductCardState extends State<_AssetProductCard> {
  int quantity = 1;
  @override Widget build(BuildContext context) => _CardFrame(image: widget.item.imageUrl, category: widget.item.category, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(widget.item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
    const SizedBox(height: 4), Text(widget.item.vendorName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: AppConstants.muted)),
    const SizedBox(height: 7), Row(children: [
      const Icon(Icons.star_rounded, size: 15, color: AppConstants.gold),
      Text(widget.item.vendorRating > 0 ? ' ' + widget.item.vendorRating.toStringAsFixed(1) : ' New supplier', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
      const Spacer(), Text(widget.item.stockCount.toString() + ' in stock', style: const TextStyle(fontSize: 9, color: AppConstants.muted)),
    ]),
    const Spacer(), Text(widget.price, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppConstants.primary)),
    Row(children: [
      const Text('Quantity', style: TextStyle(fontSize: 10, color: AppConstants.muted)), const Spacer(),
      IconButton(tooltip: 'Decrease quantity', onPressed: quantity > 1 ? () => setState(() => quantity--) : null, icon: const Icon(Icons.remove_circle_outline, size: 19)),
      Text(quantity.toString(), style: const TextStyle(fontWeight: FontWeight.w900)),
      IconButton(tooltip: 'Increase quantity', onPressed: quantity < widget.item.stockCount ? () => setState(() => quantity++) : null, icon: const Icon(Icons.add_circle_outline, size: 19)),
    ]),
    SizedBox(width: double.infinity, height: 43, child: FilledButton(onPressed: widget.item.stockCount > 0 ? () => widget.onBuy(quantity) : null, child: const Text('Buy Now'))),
  ]));
}

class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.image, required this.category, required this.child});
  final String image, category;
  final Widget child;
  @override Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppConstants.border), boxShadow: [BoxShadow(color: AppConstants.primaryText.withValues(alpha: .04), blurRadius: 18, offset: const Offset(0, 7))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Stack(children: [
        SizedBox(height: 160, width: double.infinity, child: image.isEmpty
          ? Container(color: const Color(0xFFE9E1DA), child: const Icon(Icons.checkroom_rounded, size: 42, color: AppConstants.primary))
          : CachedNetworkImage(imageUrl: image, fit: BoxFit.cover, placeholder: (_, __) => Container(color: const Color(0xFFE9E1DA), child: const Center(child: CircularProgressIndicator(strokeWidth: 2))), errorWidget: (_, __, ___) => Container(color: const Color(0xFFE9E1DA), child: const Icon(Icons.image_not_supported_outlined)))),
        Positioned(left: 10, top: 10, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .94), borderRadius: BorderRadius.circular(30)), child: Text(category.toUpperCase(), style: const TextStyle(fontSize: 8, letterSpacing: .8, fontWeight: FontWeight.w900, color: AppConstants.primary)))),
      ]),
      Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(13, 11, 13, 12), child: child)),
    ]),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);
  final String text;
  @override Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(19), decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: AppConstants.border)), child: Row(children: [const Icon(Icons.storefront_outlined, color: AppConstants.primary), const SizedBox(width: 11), Expanded(child: Text(text, style: const TextStyle(fontSize: 12, height: 1.45, color: AppConstants.muted)))]));
}
class _Loading extends StatelessWidget {
  const _Loading();
  @override Widget build(BuildContext context) => const Padding(padding: EdgeInsets.all(35), child: Center(child: CircularProgressIndicator()));
}
