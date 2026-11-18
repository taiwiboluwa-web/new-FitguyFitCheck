import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/app_constants.dart';
import '../../models/style_model.dart';
import '../../providers/app_providers.dart';
import 'style_detail_screen.dart';

const _ink = AppConstants.primaryText;
const _plum = AppConstants.primary;
const _gold = AppConstants.gold;
const _muted = AppConstants.muted;
const _line = Color(0xFFEAE3DC);
const _heroImage = 'https://images.unsplash.com/photo-1539109136881-3be0616acf4b?w=1400&q=90';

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
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<StyleModel> _filter(List<StyleModel> styles) => styles.where((style) {
        final category = _category == 'All' ||
            style.category.toLowerCase() == _category.toLowerCase();
        final query = _query.toLowerCase();
        return category &&
            (style.name.toLowerCase().contains(query) ||
                style.description.toLowerCase().contains(query));
      }).toList();

  @override
  Widget build(BuildContext context) {
    if (const bool.fromEnvironment('FITCHECK_DEMO')) {
      return const _FitCheckDemoHome();
    }
    final styles = ref.watch(stylesProvider);
    final tailorProducts = ref.watch(tailorProductsProvider).valueOrNull ?? const <StyleModel>[];
    final profile = ref.watch(currentUserProvider).valueOrNull;
    final firstName = profile?.fullName?.trim().split(' ').first;
    final greeting = firstName?.isNotEmpty == true ? firstName! : 'there';

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              sliver: SliverToBoxAdapter(child: _HomeHeader(name: greeting)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
              sliver: SliverToBoxAdapter(
                child: _SearchField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value.trim()),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
              sliver: SliverToBoxAdapter(
                child: _HeroBanner(
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Your personal style studio is coming soon.')),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 27, 22, 0),
              sliver: const SliverToBoxAdapter(
                child: _SectionHeading(
                  title: 'Explore your style',
                  subtitle: 'Find the look that feels like you.',
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 15, 22, 0),
              sliver: SliverToBoxAdapter(
                child: _CategoryRail(
                  selected: _category,
                  categories: AppConstants.categories,
                  onSelected: (value) => setState(() => _category = value),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 27, 22, 0),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    const Expanded(
                      child: _SectionHeading(
                        title: 'Trending right now',
                        subtitle: 'Looks worth saving.',
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _category = 'All';
                        _query = '';
                        _search.clear();
                      }),
                      child: const Text('View all', style: TextStyle(color: _plum, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ),
            styles.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(50),
                  child: Center(child: CircularProgressIndicator(color: _plum)),
                ),
              ),
              error: (error, stack) => SliverToBoxAdapter(
                child: _EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Styles are taking a moment',
                  message: 'Check your connection and try again.',
                  action: 'Try again',
                  onTap: () => ref.invalidate(stylesProvider),
                ),
              ),
              data: (allStyles) {
                final items = _filter([...allStyles, ...tailorProducts]);
                if (items.isEmpty) {
                  return const SliverToBoxAdapter(
                    child: _EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No styles found',
                      message: 'Try another keyword or explore a different category.',
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 125),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _StyleTile(style: items[index]),
                      childCount: items.length,
                    ),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 20,
                      childAspectRatio: .66,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/branding/fitcheck-logo.svg',
                      width: 52,
                      height: 52,
                      fit: BoxFit.contain,
                      semanticsLabel: 'Official FitCheck emblem',
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'FITCHECK',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2.1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Hello, ' + name + '.',
                    style: const TextStyle(fontSize: 27, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -1.1, color: _ink)),
                const SizedBox(height: 6),
                const Text('Let’s make getting dressed feel effortless.',
                    style: TextStyle(fontSize: 11, color: _muted)),
              ],
            ),
          ),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)),
            child: const Icon(Icons.notifications_none_rounded, color: _ink, size: 22),
          ),
        ],
      );
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search styles, fabrics and makers',
          prefixIcon: const Icon(Icons.search_rounded, color: _plum),
          suffixIcon: const Icon(Icons.tune_rounded, color: _muted, size: 19),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: _line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: _line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: _plum, width: 1.3)),
        ),
      );
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: SizedBox(
          height: 258,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(_heroImage, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF5A435A))),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xFF1B1420).withValues(alpha: .88),
                      const Color(0xFF1B1420).withValues(alpha: .52),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 17,
                left: 18,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      color: Colors.white.withValues(alpha: .18),
                      child: const Text('THE FITCHECK EDIT',
                          style: TextStyle(color: Colors.white, fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 21,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Your style.\nYour proportions.\nYour perfect fit.',
                        style: TextStyle(color: Colors.white, fontSize: 27, height: 1.03, fontWeight: FontWeight.w900, letterSpacing: -.8)),
                    const SizedBox(height: 9),
                    const Text('Discover looks made to feel like yours.',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                    const SizedBox(height: 15),
                    GestureDetector(
                      onTap: onTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Explore the collection', style: TextStyle(color: _ink, fontSize: 10, fontWeight: FontWeight.w900)),
                            SizedBox(width: 9),
                            Icon(Icons.arrow_forward_rounded, size: 14, color: _ink),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -.45, color: _ink)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: _muted)),
        ],
      );
}

class _CategoryRail extends StatelessWidget {
  const _CategoryRail({required this.selected, required this.categories, required this.onSelected});
  final String selected;
  final List<String> categories;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 39,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final item = categories[index];
            final active = selected == item;
            return ChoiceChip(
              label: Text(item),
              selected: active,
              selectedColor: _ink,
              backgroundColor: Colors.white,
              showCheckmark: false,
              side: BorderSide(color: active ? _ink : _line),
              labelStyle: TextStyle(color: active ? Colors.white : _ink, fontSize: 11, fontWeight: FontWeight.w700),
              onSelected: (_) => onSelected(item),
            );
          },
        ),
      );
}

class _StyleTile extends StatelessWidget {
  const _StyleTile({required this.style});
  final StyleModel style;

  String get price {
    final value = style.startingPrice.toStringAsFixed(0);
    return '₦' + value.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',');
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => StyleDetailScreen(style: style)),
        ),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: style.imageUrl.isEmpty
                        ? _imageFallback()
                        : CachedNetworkImage(
                            imageUrl: style.imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => _imageFallback(),
                            errorWidget: (_, __, ___) => _imageFallback(),
                          ),
                  ),
                  if (style.isTrending) const Positioned(top: 10, left: 10, child: _StyleTag('TRENDING')),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_outward_rounded, size: 15, color: _ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(style.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _ink)),
            const SizedBox(height: 4),
            Text(style.category, style: const TextStyle(fontSize: 10, color: _muted)),
            const SizedBox(height: 5),
            Text('From ' + price, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: _plum)),
          ],
        ),
      );

  Widget _imageFallback() => Container(
        color: const Color(0xFFECE4DD),
        child: const Center(child: Icon(Icons.checkroom_rounded, size: 40, color: _plum)),
      );
}

class _StyleTag extends StatelessWidget {
  const _StyleTag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(30)),
        child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .7)),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.message, this.action, this.onTap});
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 46),
        child: Column(
          children: [
            Icon(icon, color: _plum, size: 32),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 11, height: 1.5)),
            if (action != null && onTap != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onTap, child: Text(action!)),
            ],
          ],
        ),
      );
}

/// Browser-only preview content. It intentionally does not read or write Firebase.
class _FitCheckDemoHome extends StatefulWidget {
  const _FitCheckDemoHome();
  @override
  State<_FitCheckDemoHome> createState() => _FitCheckDemoHomeState();
}

class _FitCheckDemoHomeState extends State<_FitCheckDemoHome> {
  String category = 'All';
  final search = TextEditingController();
  final categories = const ['All', 'Ankara', 'Native', 'Lace', 'Casual'];
  final items = const [
    ['Modern Ankara Set', 'Ankara', '₦45,000', 'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=700&q=85'],
    ['Classic Senator Wear', 'Native', '₦38,000', 'https://images.unsplash.com/photo-1617137968427-85924c800a22?w=700&q=85'],
    ['Elegant Lace Gown', 'Lace', '₦85,000', 'https://images.unsplash.com/photo-1566174053879-31528523f8ae?w=700&q=85'],
    ['Everyday Two-Piece', 'Casual', '₦32,000', 'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=700&q=85'],
  ];

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = items.where((item) {
      final matchesCategory = category == 'All' || item[1] == category;
      final matchesSearch = search.text.isEmpty || item[0].toLowerCase().contains(search.text.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _HomeHeader(name: 'there'),
                    const SizedBox(height: 20),
                    _SearchField(controller: search, onChanged: (_) => setState(() {})),
                    const SizedBox(height: 20),
                    _HeroBanner(onTap: () => setState(() => category = 'All')),
                    const SizedBox(height: 27),
                    const _SectionHeading(title: 'Explore your style', subtitle: 'Find the look that feels like you.'),
                    const SizedBox(height: 14),
                    _CategoryRail(selected: category, categories: categories, onSelected: (value) => setState(() => category = value)),
                    const SizedBox(height: 27),
                    const _SectionHeading(title: 'Trending right now', subtitle: 'A little inspiration for your next look.'),
                  ],
                ),
              ),
            ),
            if (visible.isEmpty)
              const SliverToBoxAdapter(
                child: _EmptyState(icon: Icons.search_off_rounded, title: 'No styles found', message: 'Try another search or category.'),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 125),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = visible[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.network(
                                item[3],
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: const Color(0xFFECE4DD),
                                  child: const Center(child: Icon(Icons.checkroom_rounded, color: _plum, size: 40)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(item[0], maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: _ink)),
                          const SizedBox(height: 4),
                          Text(item[1], style: const TextStyle(color: _muted, fontSize: 10)),
                          const SizedBox(height: 4),
                          Text('From ' + item[2], style: const TextStyle(color: _plum, fontWeight: FontWeight.w900, fontSize: 11)),
                        ],
                      );
                    },
                    childCount: visible.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 19,
                    childAspectRatio: .66,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
