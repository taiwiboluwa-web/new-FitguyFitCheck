import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../models/style_model.dart';
import '../../providers/app_providers.dart';

const _ink = AppConstants.primaryText;
const _plum = AppConstants.primary;
const _gold = AppConstants.gold;
const _muted = AppConstants.muted;
const _hero = 'https://images.unsplash.com/photo-1539109136881-3be0616acf4b?w=1200&q=90';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override ConsumerState<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _search = TextEditingController();
  String _category = 'All';
  String _query = '';
  @override void dispose() { _search.dispose(); super.dispose(); }
  List<StyleModel> _filter(List<StyleModel> styles) => styles.where((s) {
    final category = _category == 'All' || s.category.toLowerCase() == _category.toLowerCase();
    final q = _query.toLowerCase();
    return category && (s.name.toLowerCase().contains(q) || s.description.toLowerCase().contains(q));
  }).toList();

  @override Widget build(BuildContext context) {
    if (const bool.fromEnvironment('FITCHECK_DEMO')) return const _FitCheckDemoHome();
    final styles = ref.watch(stylesProvider);
    final profile = ref.watch(currentUserProvider).valueOrNull;
    final firstName = profile?.fullName?.trim().split(' ').first;
    return Scaffold(body: SafeArea(child: CustomScrollView(slivers: [
      SliverPadding(padding: const EdgeInsets.fromLTRB(21,17,21,0),sliver:SliverToBoxAdapter(child:_HomeHeader(name:firstName?.isNotEmpty==true?firstName!:'there'))),
      SliverPadding(padding:const EdgeInsets.fromLTRB(21,21,21,0),sliver:SliverToBoxAdapter(child:_SearchField(controller:_search,onChanged:(v)=>setState(()=>_query=v.trim())))),
      SliverPadding(padding:const EdgeInsets.fromLTRB(21,22,21,0),sliver:SliverToBoxAdapter(child:_HeroBanner(onTap:()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Style discovery is ready for the next phase.')))))),
      SliverPadding(padding:const EdgeInsets.fromLTRB(21,25,21,0),sliver:SliverToBoxAdapter(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Find your aesthetic',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900,color:_ink)),
        const SizedBox(height:12),
        SizedBox(height:39,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:AppConstants.categories.length,separatorBuilder:(_,__)=>const SizedBox(width:8),itemBuilder:(context,i){
          final item=AppConstants.categories[i],selected=_category==item;
          return ChoiceChip(label:Text(item),selected:selected,selectedColor:_ink,backgroundColor:Colors.white,showCheckmark:false,side:BorderSide(color:selected?_ink:const Color(0xFFEAE3DC)),labelStyle:TextStyle(color:selected?Colors.white:_ink,fontSize:11,fontWeight:FontWeight.w700),onSelected:(_)=>setState(()=>_category=item));
        })),
      ])))),
      SliverPadding(padding:const EdgeInsets.fromLTRB(21,25,21,0),sliver:SliverToBoxAdapter(child:Row(children:[const Expanded(child:Text('Trending right now',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900,color:_ink))),TextButton(onPressed:()=>setState(()=>_category='All'),child:const Text('See all',style:TextStyle(color:_plum,fontWeight:FontWeight.w800)))]))),
      styles.when(
        loading:()=>const SliverFillRemaining(hasScrollBody:false,child:Center(child:CircularProgressIndicator(color:_plum))),
        error:(e,s)=>SliverFillRemaining(hasScrollBody:false,child:Center(child:TextButton(onPressed:()=>ref.invalidate(stylesProvider),child:const Text('Unable to load styles • Try again')))),
        data:(all){final items=_filter(all);if(items.isEmpty)return const SliverFillRemaining(hasScrollBody:false,child:Center(child:Text('No styles found. Try another search.')));return SliverPadding(padding:const EdgeInsets.fromLTRB(21,13,21,120),sliver:SliverGrid(delegate:SliverChildBuilderDelegate((context,i)=>_StyleTile(style:items[i]),childCount:items.length),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:13,mainAxisSpacing:18,childAspectRatio:.66)));},
      ),
    ])));
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.name});
  final String name;
  @override Widget build(BuildContext c)=>Row(children:[
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('FITCHECK  /  YOUR STYLE SPACE',style:TextStyle(fontSize:9,fontWeight:FontWeight.w900,letterSpacing:1.7,color:_plum)),
      const SizedBox(height:8),Text('Hello, '+name+'.',style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900,letterSpacing:-.8,color:_ink)),
      const SizedBox(height:3),const Text('Let’s find something made for you.',style:TextStyle(fontSize:11,color:_muted)),
    ])),
    Container(width:43,height:43,decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(15),border:Border.all(color:const Color(0xFFEAE3DC))),child:const Icon(Icons.notifications_none_rounded,color:_ink)),
  ]);
}
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller,required this.onChanged});
  final TextEditingController controller;final ValueChanged<String> onChanged;
  @override Widget build(BuildContext c)=>TextField(controller:controller,onChanged:onChanged,decoration:InputDecoration(hintText:'Search styles, fabrics, designers...',prefixIcon:const Icon(Icons.search_rounded,color:_plum),suffixIcon:const Icon(Icons.tune_rounded,color:_muted,size:19),filled:true,fillColor:Colors.white,border:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:BorderSide.none),enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(16),borderSide:const BorderSide(color:Color(0xFFEAE3DC)))));
}
class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onTap});final VoidCallback onTap;
  @override Widget build(BuildContext c)=>ClipRRect(borderRadius:BorderRadius.circular(25),child:SizedBox(height:245,child:Stack(fit:StackFit.expand,children:[
    Image.network(_hero,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const ColoredBox(color:Color(0xFFE8DFD8))),
    DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.centerLeft,end:Alignment.centerRight,colors:[_ink.withValues(alpha:.78),_ink.withValues(alpha:.05)]))),
    Positioned(left:19,top:20,child:ClipRRect(borderRadius:BorderRadius.circular(30),child:BackdropFilter(filter:ImageFilter.blur(sigmaX:12,sigmaY:12),child:Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:7),color:Colors.white.withValues(alpha:.22),child:const Text('THE FITCHECK EDIT',style:TextStyle(color:Colors.white,fontSize:9,letterSpacing:1.5,fontWeight:FontWeight.w900)))))),
    Positioned(left:20,bottom:22,right:18,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Wear your\\nconfidence.',style:TextStyle(color:Colors.white,fontSize:30,height:1.02,fontWeight:FontWeight.w900,letterSpacing:-.8)),
      const SizedBox(height:8),const Text('Discover looks. Find your maker. Own your fit.',style:TextStyle(color:Colors.white70,fontSize:10)),
      const SizedBox(height:13),GestureDetector(onTap:onTap,child:Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(30)),child:const Row(mainAxisSize:MainAxisSize.min,children:[Text('Explore collection',style:TextStyle(color:_ink,fontSize:10,fontWeight:FontWeight.w900)),SizedBox(width:8),Icon(Icons.arrow_forward_rounded,size:14,color:_ink)]))),
    ])),
  ])));
}
class _StyleTile extends StatelessWidget {
  const _StyleTile({required this.style});final StyleModel style;
  String get price{final s=style.startingPrice.toStringAsFixed(0);return '₦'+s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'),(m)=>',');}
  @override Widget build(BuildContext c)=>InkWell(onTap:()=>ScaffoldMessenger.of(c).showSnackBar(SnackBar(content:Text(style.name+' selected — style details will open in the next phase.'))),borderRadius:BorderRadius.circular(19),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Expanded(child:Stack(fit:StackFit.expand,children:[
      ClipRRect(borderRadius:BorderRadius.circular(19),child:style.imageUrl.isEmpty?_fallback():CachedNetworkImage(imageUrl:style.imageUrl,fit:BoxFit.cover,placeholder:(_,__)=>_fallback(),errorWidget:(_,__,___)=>_fallback())),
      if(style.isTrending)const Positioned(top:9,left:9,child:_Tag('TRENDING')),
      Positioned(right:9,bottom:9,child:Container(padding:const EdgeInsets.all(8),decoration:const BoxDecoration(color:Colors.white,shape:BoxShape.circle),child:const Icon(Icons.arrow_outward_rounded,size:15,color:_ink))),
    ])),
    const SizedBox(height:9),Text(style.name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w900,color:_ink)),
    const SizedBox(height:3),Text(style.category,style:const TextStyle(fontSize:10,color:_muted)),
    const SizedBox(height:4),Text('From '+price,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w900,color:_plum)),
  ]));
  Widget _fallback()=>Container(color:const Color(0xFFECE4DD),child:const Center(child:Icon(Icons.checkroom_rounded,size:40,color:_plum)));
}
class _Tag extends StatelessWidget {
  const _Tag(this.label);final String label;
  @override Widget build(BuildContext c)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:6),decoration:BoxDecoration(color:_gold,borderRadius:BorderRadius.circular(30)),child:Text(label,style:const TextStyle(color:Colors.white,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:.7)));
}

/// Local browser preview content; intentionally does not read or write Firebase.
class _FitCheckDemoHome extends StatefulWidget {
  const _FitCheckDemoHome();@override State<_FitCheckDemoHome> createState()=>_FitCheckDemoHomeState();
}
class _FitCheckDemoHomeState extends State<_FitCheckDemoHome>{
  String category='All';final search=TextEditingController();
  final categories=['All','Ankara','Native','Lace','Casual'];
  final items=[
    ['Modern Ankara Set','Ankara','₦45,000','https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=700&q=85'],
    ['Classic Senator Wear','Native','₦38,000','https://images.unsplash.com/photo-1617137968427-85924c800a22?w=700&q=85'],
    ['Elegant Lace Gown','Lace','₦85,000','https://images.unsplash.com/photo-1566174053879-31528523f8ae?w=700&q=85'],
    ['Everyday Two-Piece','Casual','₦32,000','https://images.unsplash.com/photo-1483985988355-763728e1935b?w=700&q=85'],
  ];
  @override void dispose(){search.dispose();super.dispose();}
  @override Widget build(BuildContext c){
    final visible=items.where((x)=>(category=='All'||x[1]==category)&&(search.text.isEmpty||x[0].toLowerCase().contains(search.text.toLowerCase()))).toList();
    return Scaffold(body:SafeArea(child:CustomScrollView(slivers:[
      SliverPadding(padding:const EdgeInsets.fromLTRB(21,17,21,0),sliver:SliverToBoxAdapter(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const _HomeHeader(name:'there'),const SizedBox(height:19),_SearchField(controller:search,onChanged:(_)=>setState((){})),const SizedBox(height:19),
        _HeroBanner(onTap:()=>setState(()=>category='All')),
        const SizedBox(height:24),const Text('Find your aesthetic',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900,color:_ink)),const SizedBox(height:11),
        SizedBox(height:39,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:categories.length,separatorBuilder:(_,__)=>const SizedBox(width:8),itemBuilder:(c,i){final x=categories[i],selected=category==x;return ChoiceChip(label:Text(x),selected:selected,selectedColor:_ink,showCheckmark:false,labelStyle:TextStyle(color:selected?Colors.white:_ink,fontSize:11,fontWeight:FontWeight.w700),onSelected:(_)=>setState(()=>category=x));})),
        const SizedBox(height:22),const Text('Trending right now',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900,color:_ink)),
      ]))),
      SliverPadding(padding:const EdgeInsets.fromLTRB(21,14,21,115),sliver:SliverGrid(delegate:SliverChildBuilderDelegate((c,i){final x=visible[i];return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(18),child:Image.network(x[3],width:double.infinity,fit:BoxFit.cover,errorBuilder:(_,__,___)=>Container(color:const Color(0xFFECE4DD),child:const Icon(Icons.checkroom_rounded,color:_plum,size:40))))),
        const SizedBox(height:8),Text(x[0],maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w900,fontSize:12,color:_ink)),const SizedBox(height:3),Text(x[1],style:const TextStyle(color:_muted,fontSize:10)),const SizedBox(height:3),Text('From '+x[2],style:const TextStyle(color:_plum,fontWeight:FontWeight.w900,fontSize:11)),
      ]);},childCount:visible.length),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:13,mainAxisSpacing:17,childAspectRatio:.67))),
    ])));
  }
}
