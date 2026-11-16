import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../models/style_model.dart';
import '../../providers/app_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  String _category = 'All';
  String _query = '';

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  List<StyleModel> _filter(List<StyleModel> styles) => styles.where((style) {
    final categoryMatches = _category == 'All' || style.category.toLowerCase() == _category.toLowerCase();
    final q = _query.toLowerCase();
    final searchMatches = style.name.toLowerCase().contains(q) || style.description.toLowerCase().contains(q);
    return categoryMatches && searchMatches;
  }).toList();

  @override
  Widget build(BuildContext context) {
    if (const bool.fromEnvironment('FITCHECK_DEMO')) {
      return const _FitCheckDemoHome();
    }
    final styles = ref.watch(stylesProvider);
    final profile = ref.watch(currentUserProvider).valueOrNull;
    final firstName = profile?.fullName?.trim().split(' ').first;
    return Scaffold(
      body: SafeArea(child: CustomScrollView(slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
          sliver: SliverToBoxAdapter(child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('FITCHECK', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 3, color: AppConstants.gold)),
              const SizedBox(height: 9),
              Text('Hello, ${firstName?.isNotEmpty == true ? firstName : 'there'}.',
                style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text('Find your next perfect fit.', style: TextStyle(fontSize: 13, color: Colors.black54)),
            ])),
            Container(width: 47, height: 47, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
              child: const Icon(Icons.notifications_none_rounded)),
          ]))),
        SliverPadding(padding: const EdgeInsets.fromLTRB(22, 27, 22, 0),
          sliver: SliverToBoxAdapter(child: TextField(
            controller: _search,
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: InputDecoration(
              hintText: 'Search styles, outfits...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty ? const Icon(Icons.tune_rounded) : IconButton(
                onPressed: () { _search.clear(); setState(() => _query = ''); },
                icon: const Icon(Icons.close),
              ),
            ),
          ))),
        SliverPadding(padding: const EdgeInsets.fromLTRB(22, 25, 22, 0),
          sliver: SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Explore categories', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            SizedBox(height: 42, child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: AppConstants.categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final item = AppConstants.categories[index];
                final selected = _category == item;
                return ChoiceChip(
                  label: Text(item), selected: selected,
                  onSelected: (_) => setState(() => _category = item),
                  selectedColor: AppConstants.primaryText,
                  backgroundColor: Colors.white,
                  showCheckmark: false,
                  side: BorderSide(color: selected ? AppConstants.primaryText : const Color(0xFFEAE7E0)),
                  labelStyle: TextStyle(color: selected ? Colors.white : AppConstants.primaryText, fontWeight: FontWeight.w600, fontSize: 12),
                );
              },
            )),
          ]))),
        SliverPadding(padding: const EdgeInsets.fromLTRB(22, 28, 22, 0),
          sliver: SliverToBoxAdapter(child: Row(children: [
            const Expanded(child: Text('Trending styles', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
            TextButton(onPressed: () => setState(() { _category = 'All'; _query = ''; _search.clear(); }),
              child: const Text('View all', style: TextStyle(color: AppConstants.gold, fontWeight: FontWeight.w800))),
          ]))),
        styles.when(
          loading: () => const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator(color: AppConstants.gold))),
          error: (error, stack) => SliverFillRemaining(hasScrollBody: false, child: Center(child: Column(
            mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('Unable to load styles. Check your connection.'),
              TextButton(onPressed: () => ref.invalidate(stylesProvider), child: const Text('Try again')),
            ],
          ))),
          data: (all) {
            final filtered = _filter(all);
            if (filtered.isEmpty) return const SliverFillRemaining(
              hasScrollBody: false, child: Center(child: Text('No styles found. Try another search or category.')));
            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => StyleCard(style: filtered[index]),
                  childCount: filtered.length,
                ),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, crossAxisSpacing: 15, mainAxisSpacing: 20, childAspectRatio: .64,
                ),
              ),
            );
          },
        ),
      ])),
    );
  }
}

class StyleCard extends StatelessWidget {
  const StyleCard({super.key, required this.style});
  final StyleModel style;

  String get _price {
    final amount = style.startingPrice.toStringAsFixed(0);
    final formatted = amount.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
    return '₦$formatted';
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${style.name} selected — try-on studio is coming in Phase 2.')),
    ),
    borderRadius: BorderRadius.circular(17),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Stack(fit: StackFit.expand, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(17),
          child: style.imageUrl.isEmpty
            ? _fallback()
            : CachedNetworkImage(
                imageUrl: style.imageUrl, fit: BoxFit.cover,
                placeholder: (_, __) => _fallback(),
                errorWidget: (_, __, ___) => _fallback(),
              ),
        ),
        if (style.isTrending) Positioned(top: 10, left: 10, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: AppConstants.gold, borderRadius: BorderRadius.circular(30)),
          child: const Text('TRENDING', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: .7)),
        )),
        Positioned(bottom: 10, right: 10, child: Container(
          padding: const EdgeInsets.all(9),
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: const Icon(Icons.arrow_outward_rounded, size: 17),
        )),
      ])),
      const SizedBox(height: 11),
      Text(style.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(style.category, style: const TextStyle(color: Colors.black54, fontSize: 11)),
      const SizedBox(height: 5),
      Text('From $_price', style: const TextStyle(color: AppConstants.gold, fontSize: 13, fontWeight: FontWeight.w800)),
    ]),
  );

  Widget _fallback() => Container(
    color: const Color(0xFFECE7DD),
    child: const Center(child: Icon(Icons.checkroom_outlined, size: 42, color: AppConstants.gold)),
  );
}

/// Local sample content for the Vercel preview; no Firestore reads or writes.
class _FitCheckDemoHome extends StatefulWidget {
  const _FitCheckDemoHome();
  @override
  State<_FitCheckDemoHome> createState() => _FitCheckDemoHomeState();
}

class _FitCheckDemoHomeState extends State<_FitCheckDemoHome> {
  String category = 'All';
  final categories = const ['All', 'Ankara', 'Native', 'Lace', 'Casual'];
  final styles = const [
    ['Modern Ankara Set', 'Ankara', '₦45,000'],
    ['Classic Senator Wear', 'Native', '₦38,000'],
    ['Elegant Lace Gown', 'Lace', '₦85,000'],
    ['Everyday Two-Piece', 'Casual', '₦32,000'],
  ];
  @override
  Widget build(BuildContext context) {
    final visible = styles.where((s) => category == 'All' || s[1] == category).toList();
    return Scaffold(
      body: SafeArea(child: CustomScrollView(slivers: [
        SliverPadding(padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
          sliver: SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('FITCHECK', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 3, color: AppConstants.gold)),
            const SizedBox(height: 10),
            const Text('Hello, there.', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            const Text('Find your next perfect fit.', style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 22),
            TextField(decoration: InputDecoration(hintText: 'Search styles, outfits...', prefixIcon: const Icon(Icons.search))),
          ]))),
        SliverPadding(padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
          sliver: SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Explore categories', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: categories.map((c) => ChoiceChip(
              label: Text(c), selected: category == c,
              selectedColor: AppConstants.primaryText,
              labelStyle: TextStyle(color: category == c ? Colors.white : AppConstants.primaryText),
              onSelected: (_) => setState(() => category = c),
            )).toList()),
            const SizedBox(height: 22),
            const Text('Trending styles', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ]))),
        SliverPadding(padding: const EdgeInsets.fromLTRB(22, 16, 22, 30),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate((context, index) {
              final item = visible[index];
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(color: const Color(0xFFF3E8DA), borderRadius: BorderRadius.circular(17)),
                  child: const Center(child: Icon(Icons.checkroom_outlined, size: 54, color: AppConstants.gold)),
                )),
                const SizedBox(height: 9),
                Text(item[0], maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(item[1], style: const TextStyle(color: Colors.black54, fontSize: 11)),
                const SizedBox(height: 4),
                Text('From ${item[2]}', style: const TextStyle(color: AppConstants.gold, fontWeight: FontWeight.w800)),
              ]);
            }, childCount: visible.length),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, crossAxisSpacing: 15, mainAxisSpacing: 20, childAspectRatio: .78,
            ),
          )),
      ])),
    );
  }
}
