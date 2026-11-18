import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'avatar_3d_viewer.dart';
import '../account/account_screen.dart';
import '../../models/tailor_model.dart';
import 'body_scan_screen.dart';
import '../../core/constants/app_constants.dart';
import '../home/home_screen.dart';
import '../tailor/tailor_studio_screen.dart';
import '../marketplace/marketplace_screen.dart';
import '../marketplace/supplier_studio_screen.dart';
import '../../providers/app_providers.dart';

const _ink = AppConstants.primaryText;
const _plum = AppConstants.primary;
const _gold = AppConstants.gold;
const _muted = AppConstants.muted;
 
Widget _personalisedTwinViewer({
  required double height,
  String? outfit,
  String environment = 'studio',
  String animation = 'idle',
  String detail = 'low',
  String outfitColor = '#60466b',
}) {
  if (Firebase.apps.isEmpty) {
    return Avatar3DViewer(
      height: height, outfit: outfit, environment: environment,
      animation: animation, detail: detail, outfitColor: outfitColor,
    );
  }
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    return Avatar3DViewer(
      height: height, outfit: outfit, environment: environment,
      animation: animation, detail: detail, outfitColor: outfitColor,
    );
  }
  return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('users').doc(user.uid)
        .collection('measurements').doc('profile').snapshots(),
    builder: (context, snapshot) {
      final raw = snapshot.data?.data()?['values'];
      final values = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      const keys = ['height','bust','waist','hips','shoulder','armLength','inseam'];
      const modelKeys = {'shoulder':'shoulders'};
      final measurements = <String, double>{};
      for (final key in keys) {
        final value = values[key];
        if (value is num && value > 0) {
          measurements[modelKeys[key] ?? key] = value.toDouble();
        }
      }
      return Avatar3DViewer(
        height: height,
        outfit: outfit,
        environment: environment,
        animation: animation,
        detail: detail,
        outfitColor: outfitColor,
        modelMeasurements: measurements.isEmpty ? null : measurements,
      );
    },
  );
}


class FitCheckShell extends ConsumerStatefulWidget {
  const FitCheckShell({super.key, this.demoRole});
  final String? demoRole;
  @override ConsumerState<FitCheckShell> createState() => _FitCheckShellState();
}
class _FitCheckShellState extends ConsumerState<FitCheckShell> {
  int tab = 0;
  @override Widget build(BuildContext context) {
    final isDemo = kIsWeb && const bool.fromEnvironment('FITCHECK_DEMO');
    final role = isDemo ? (widget.demoRole ?? 'customer') : (ref.watch(currentUserProvider).valueOrNull?.role ?? 'customer');
    final isTailor = role == 'tailor';
    final isSupplier = role == 'supplier';
    final pages = <Widget>[
      const HomeScreen(), const AvatarBuilderScreen(), const VirtualTryOnScreen(),
      const TailorsScreen(), const MarketplaceScreen(), const MeasurementsScreen(),
      if (isTailor) const TailorStudioScreen(),
      if (isSupplier) const SupplierStudioScreen(),
    ];
    final destinations = <NavigationDestination>[
      const NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore_rounded), label: 'Discover'),
      const NavigationDestination(icon: Icon(Icons.view_in_ar_outlined), selectedIcon: Icon(Icons.view_in_ar_rounded), label: 'My Twin'),
      const NavigationDestination(icon: Icon(Icons.checkroom_outlined), selectedIcon: Icon(Icons.checkroom_rounded), label: 'Try-on'),
      const NavigationDestination(icon: Icon(Icons.design_services_outlined), selectedIcon: Icon(Icons.design_services_rounded), label: 'Makers'),
      const NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront_rounded), label: 'Market'),
      const NavigationDestination(icon: Icon(Icons.straighten_outlined), selectedIcon: Icon(Icons.straighten_rounded), label: 'Fit profile'),
      if (isTailor) const NavigationDestination(icon: Icon(Icons.dashboard_customize_outlined), selectedIcon: Icon(Icons.dashboard_customize_rounded), label: 'Studio'),
      if (isSupplier) const NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2_rounded), label: 'Supplier Studio'),
    ];
    if (tab >= pages.length) tab = 0;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: tab, children: pages),
      floatingActionButton: isDemo ? null : FloatingActionButton.small(
        heroTag: 'fitcheck-account',
        tooltip: 'Account settings',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const AccountScreen()),
        ),
        child: const Icon(Icons.person_outline_rounded),
      ),
      bottomNavigationBar: SafeArea(minimum: const EdgeInsets.fromLTRB(8, 0, 8, 10), child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: Container(
          decoration: BoxDecoration(color: AppConstants.surface.withValues(alpha: .94), borderRadius: BorderRadius.circular(25), border: Border.all(color: AppConstants.border), boxShadow: [BoxShadow(color: _ink.withValues(alpha: .1), blurRadius: 25, offset: const Offset(0, 9))]),
          child: NavigationBar(
            height: 72, selectedIndex: tab,
            onDestinationSelected: (v) => setState(() => tab = v),
            backgroundColor: Colors.transparent,
            indicatorColor: const Color(0xFF493258),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: destinations,
          ),
        )),
      )),
    );
  }
}

class FitPage extends StatelessWidget {
  const FitPage({super.key, required this.title, required this.subtitle, required this.child});
  final String title, subtitle; final Widget child;
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: CustomScrollView(slivers: [
    SliverPadding(padding: const EdgeInsets.fromLTRB(22, 15, 22, 30), sliver: SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [InkWell(onTap: () => Navigator.maybePop(context), borderRadius: BorderRadius.circular(30), child: const CircleAvatar(backgroundColor: AppConstants.surface, child: Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _ink))), const Spacer(), const Text('FITCHECK STUDIO', style: TextStyle(fontSize: 9, letterSpacing: 2, color: _muted, fontWeight: FontWeight.w900)), const Spacer(), const SizedBox(width: 40)]),
      const SizedBox(height: 25),
      Text(title, style: const TextStyle(fontSize: 29, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -1, color: _ink)),
      const SizedBox(height: 8), Text(subtitle, style: const TextStyle(color: _muted, fontSize: 13, height: 1.5)),
      const SizedBox(height: 24), child,
    ]))),
  ])));
}
class FitHeading extends StatelessWidget {
  const FitHeading(this.text, {super.key, this.trailing});
  final String text; final Widget? trailing;
  @override Widget build(BuildContext c) => Row(children: [Expanded(child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: _ink))), if (trailing != null) trailing!]);
}
class FitButton extends StatelessWidget {
  const FitButton(this.text, this.onTap, {super.key});
  final String text; final VoidCallback onTap;
  @override Widget build(BuildContext c) => SizedBox(width: double.infinity, height: 55, child: FilledButton(onPressed: onTap, style: FilledButton.styleFrom(backgroundColor: _ink, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17))), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Text(text, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(width: 9), const Icon(Icons.arrow_forward_rounded, size: 18)])));
}

class AvatarBuilderScreen extends StatefulWidget {
  const AvatarBuilderScreen({super.key});

  @override
  State<AvatarBuilderScreen> createState() => _AvatarBuilderScreenState();
}

class _AvatarBuilderScreenState extends State<AvatarBuilderScreen> {
  @override
  Widget build(BuildContext context) {
    final hasModel = kIsWeb;

    return FitPage(
      title: 'Your digital twin.',
      subtitle: 'A personal fitting studio shaped around your proportions and style.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppConstants.surface,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: _gold.withValues(alpha: .16),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'AVATAR ATELIER',
                        style: TextStyle(
                          color: Color(0xFFD9B86C),
                          fontSize: 10,
                          letterSpacing: 2.2,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withValues(alpha: .16)),
                      ),
                      child: Text(
                        hasModel ? 'ARA 3D ENGINE' : 'NATIVE MODEL PENDING',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  hasModel ? 'Meet your fit,\nfrom every angle.' : 'Your fit deserves\na better reflection.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    height: 1.08,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.8,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  hasModel
                      ? 'Build a rigged character and adjust body proportions, heritage, complexion tint, hairstyle, expression and fitted outfit in the live Ara 3D stage. Changes rebuild the character mesh.'
                      : 'The live Ara character engine is currently connected to the web experience. Native model packaging is the next integration step.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .7),
                    fontSize: 12,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 17),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BodyScanScreen()),
                    ),
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Create my body model with camera'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: .35)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _personalisedTwinViewer(height: 440),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const FitHeading('Personal appearance'),
          const SizedBox(height: 5),
          const Text(
            'Your appearance profile is kept separate from the measurements you choose to share with a tailor.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 15),
          _StudioOption(
            icon: Icons.face_retouching_natural_rounded,
            title: 'Face, hair & expression',
            subtitle: 'Hair, facial expression and the Ara face foundation',
            status: 'PARTIAL CONTROLS',
          ),
          const SizedBox(height: 10),
          _StudioOption(
            icon: Icons.palette_outlined,
            title: 'Skin & complexion',
            subtitle: 'Natural complexion and undertone preferences',
            status: 'MODEL INTEGRATION NEXT',
          ),
          const SizedBox(height: 10),
          _StudioOption(
            icon: Icons.accessibility_new_rounded,
            title: 'Body proportions',
            subtitle: 'Use your saved fit measurements as the source of truth',
            status: 'FIT PROFILE',
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF33253D).withValues(alpha: .72),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppConstants.border),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.verified_user_outlined, color: _plum, size: 19),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your face references and body measurements are personal data. FitCheck should only use them for your avatar and fitting experience, with your permission.',
                    style: TextStyle(color: _ink, fontSize: 11, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioOption extends StatelessWidget {
  const _StudioOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.status,
  });
  final IconData icon;
  final String title, subtitle, status;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppConstants.surface.withValues(alpha: .92),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppConstants.border),
      boxShadow: [
        BoxShadow(
          color: _ink.withValues(alpha: .035),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFF3A2948),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: _plum, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 13)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: _muted, fontSize: 10, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right_rounded, color: _muted),
      ],
    ),
  );
}

class MeasurementsScreen extends StatefulWidget {
  const MeasurementsScreen({super.key});
  @override State<MeasurementsScreen> createState() => _MeasurementsScreenState();
}
class _MeasurementsScreenState extends State<MeasurementsScreen> {
  static const labels = <String,String>{
    'height':'Height','bust':'Bust / chest circumference','waist':'Waist circumference',
    'hips':'Hip / seat circumference','shoulder':'Shoulder width','armLength':'Arm length',
    'sleeveLength':'Sleeve length','neck':'Neck circumference','bicep':'Upper arm circumference',
    'wrist':'Wrist circumference','thigh':'Thigh circumference','inseam':'Inside leg / inseam',
    'outseam':'Outside leg / outseam','dressLength':'Full garment length',
  };
  final fields = <String,TextEditingController>{for(final key in labels.keys) key:TextEditingController()};
  String unit='cm'; bool loading=true; bool saving=false; String? error; String? savedAt;
  @override void initState(){super.initState();_load();}
  @override void dispose(){for(final c in fields.values){c.dispose();}super.dispose();}
  Future<void> _load() async {
    if(Firebase.apps.isEmpty||FirebaseAuth.instance.currentUser==null){if(mounted)setState(()=>loading=false);return;}
    try{
      final uid=FirebaseAuth.instance.currentUser!.uid;
      final doc=await FirebaseFirestore.instance.collection('users').doc(uid).collection('measurements').doc('profile').get();
      if(!mounted)return;
      if(doc.exists){
        final data=doc.data()??{};
        final values=Map<String,dynamic>.from(data['values'] as Map? ?? {});
        unit=data['displayUnit']=='in'?'in':'cm';
        final factor=unit=='in'?1/2.54:1.0;
        for(final e in values.entries){final c=fields[e.key];if(c!=null&&e.value is num)c.text=((e.value as num).toDouble()*factor).toStringAsFixed(1);}
        final updated=data['updatedAt']; savedAt=updated is Timestamp?updated.toDate().toLocal().toString().substring(0,16):null;
      }
    }catch(_){error='Your saved measurements could not be loaded. Check your connection and try again.';}
    finally{if(mounted)setState(()=>loading=false);}
  }
  void _setUnit(String next){
    if(next==unit)return; final factor=next=='in'?1/2.54:2.54;
    for(final c in fields.values){final n=double.tryParse(c.text.trim());if(n!=null)c.text=(n*factor).toStringAsFixed(1);}
    setState(()=>unit=next);
  }
  Future<void> _save() async {
    if(Firebase.apps.isEmpty||FirebaseAuth.instance.currentUser==null){setState(()=>error='Sign in with the live FitCheck account to securely save measurements.');return;}
    final values=<String,double>{};
    for(final e in fields.entries){
      final raw=e.value.text.trim();if(raw.isEmpty)continue;
      final n=double.tryParse(raw);
      if(n==null||n<=0){setState(()=>error='Please enter a valid '+labels[e.key]!.toLowerCase()+'.');return;}
      values[e.key]=n*(unit=='in'?2.54:1);
    }
    if(values.isEmpty){setState(()=>error='Add at least one measurement before saving.');return;}
    setState(() { saving=true; error=null; });
    try{
      final uid=FirebaseAuth.instance.currentUser!.uid;
      await FirebaseFirestore.instance.collection('users').doc(uid).collection('measurements').doc('profile').set({
        'userId':uid,'values':values,'unit':'cm','displayUnit':unit,'heightCm':values['height'],'updatedAt':FieldValue.serverTimestamp(),
      },SetOptions(merge:true));
      if(mounted){setState(()=>savedAt='Just now');ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Your measurements have been saved securely.')));}
    }catch(_){if(mounted)setState(()=>error='We could not save your measurements. Your entries are still here; please retry.');}
    finally{if(mounted)setState(()=>saving=false);}
  }
  @override Widget build(BuildContext context)=>FitPage(
    title:'Made to fit you.',
    subtitle:'Keep your body measurements in real-world units. Switch between centimetres and inches at any time.',
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:const Color(0xFF33253D),borderRadius:BorderRadius.circular(22)),child:const Row(children:[
        Icon(Icons.straighten_rounded,size:42,color:_plum),SizedBox(width:14),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('YOUR FIT PROFILE',style:TextStyle(fontSize:9,letterSpacing:1.4,color:_plum,fontWeight:FontWeight.w900)),
          SizedBox(height:7),Text('Measurements that move with you.',style:TextStyle(fontSize:16,height:1.25,fontWeight:FontWeight.w900,color:_ink)),
          SizedBox(height:5),Text('Values are stored in centimetres and displayed in your chosen unit.',style:TextStyle(fontSize:11,color:_muted)),
        ])),
      ])),
      const SizedBox(height:22),
      Row(children:[const Expanded(child:FitHeading('Measurement details')),SegmentedButton<String>(
        segments:const [ButtonSegment(value:'cm',label:Text('CM')),ButtonSegment(value:'in',label:Text('IN'))],
        selected:{unit},onSelectionChanged:(v)=>_setUnit(v.first),
      )]),
      const SizedBox(height:10),
      if(loading)const Padding(padding:EdgeInsets.all(28),child:Center(child:CircularProgressIndicator(color:_plum)))
      else ...[
        ...fields.entries.map((e)=>Padding(padding:const EdgeInsets.only(bottom:9),child:Container(
          padding:const EdgeInsets.fromLTRB(14,3,12,3),
          decoration:BoxDecoration(color:AppConstants.elevatedSurface,borderRadius:BorderRadius.circular(15),border:Border.all(color:const Color(0xFF403249))),
          child:Row(children:[
            Expanded(child:Text(labels[e.key]!,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12))),
            SizedBox(width:112,child:TextField(controller:e.value,keyboardType:const TextInputType.numberWithOptions(decimal:true),textAlign:TextAlign.end,decoration:InputDecoration(suffixText:unit,hintText:'—',border:InputBorder.none,contentPadding:const EdgeInsets.symmetric(vertical:11)))),
          ]),
        ))),
        if(savedAt!=null)Padding(padding:const EdgeInsets.only(bottom:9),child:Text('Last saved: '+savedAt!,style:const TextStyle(fontSize:10,color:_muted))),
        if(error!=null)Padding(padding:const EdgeInsets.only(bottom:10),child:Text(error!,style:const TextStyle(color:Colors.red,fontSize:11))),
        SizedBox(width:double.infinity,height:52,child:FilledButton.icon(
          onPressed:saving?null:_save,
          icon:saving?const SizedBox(width:17,height:17,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.save_outlined),
          label:Text(saving?'Saving measurements...':'Save measurements'),
        )),
      ],
      const SizedBox(height:12),
      const Center(child:Text('Your fit profile stays private. Measurements are shared with a tailor only when you approve it for an order.',textAlign:TextAlign.center,style:TextStyle(fontSize:10,color:_muted,height:1.5))),
    ]),
  );
}

class VirtualTryOnScreen extends StatefulWidget {
  const VirtualTryOnScreen({super.key});
  @override State<VirtualTryOnScreen> createState()=>_VirtualTryOnScreenState();
}
class _VirtualTryOnScreenState extends State<VirtualTryOnScreen>{
  String outfit='set_ankara_peplum',environment='studio',pose='idle',quality='low';
  Color garmentColor=const Color(0xFF754A91);
  static const garments=< (String,String)>[
    ('set_ankara_peplum','Ankara peplum & skirt'),('set_ankara_gown','Ankara gown'),
    ('set_aso_ebi','Aso-ebi lace & gele'),('set_wedding_gown','Wedding gown'),
    ('set_pantsuit','Tailored pantsuit'),('set_suit_tie','Suit & tie'),
    ('set_street_tee_jeans','Tee & jeans'),('set_pastel_suit','Resort suit'),('set_thobe','Thobe'),
  ];
  static const scenes=< (String,String,IconData)>[
    ('studio','Studio',Icons.view_in_ar_rounded),('runway','Runway',Icons.directions_walk_rounded),
    ('walkway','Walkway',Icons.route_rounded),('mall','Fashion mall',Icons.storefront_rounded),
    ('garden','Garden',Icons.park_rounded),('rooftop','Rooftop',Icons.location_city_rounded),
    ('gallery','Gallery',Icons.museum_rounded),
  ];
  static const poses=< (String,String)>[
    ('idle','Natural'),('walk','Runway walk'),('wave','Wave'),('cheer','Pose'),
  ];
  static const colors=<Color>[
    Color(0xFF754A91),Color(0xFF171717),Color(0xFFF0E5D2),Color(0xFF8C2438),
    Color(0xFF254B45),Color(0xFFD9B86C),Color(0xFF315A8A),
  ];
  String get colorHex=>garmentColor.value.toRadixString(16).substring(2);
  @override Widget build(BuildContext context)=>FitPage(
    title:'Your fitting studio.',
    subtitle:'Choose a garment, step into a scene and see your digital twin from every angle.',
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Container(
        padding:const EdgeInsets.all(7),
        decoration:BoxDecoration(color:AppConstants.surface,borderRadius:BorderRadius.circular(25)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Padding(padding:const EdgeInsets.fromLTRB(12,10,12,3),child:Row(children:[
            const Expanded(child:Text('YOUR DIGITAL TWIN',style:TextStyle(color:_gold,fontSize:9,letterSpacing:1.5,fontWeight:FontWeight.w900))),
            Text(scenes.firstWhere((s)=>s.$1==environment).$2.toUpperCase(),style:const TextStyle(color:_gold,fontSize:8,fontWeight:FontWeight.w800)),
          ])),
          _personalisedTwinViewer(outfit:outfit,height:540,environment:environment,animation:pose,detail:quality,outfitColor:'#'+colorHex),
          const Padding(padding:EdgeInsets.fromLTRB(12,4,12,12),child:Text('Drag to rotate 360° · Pinch to zoom · Your avatar settings are reused from this device',style:TextStyle(color:Colors.white70,fontSize:9))),
        ]),
      ),
      const SizedBox(height:20),
      const FitHeading('Choose the garment'),
      const SizedBox(height:9),
      DropdownButtonFormField<String>(
        value:outfit,isExpanded:true,
        decoration:InputDecoration(labelText:'Garment style',filled:true,fillColor:AppConstants.elevatedSurface,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14))),
        items:garments.map((item)=>DropdownMenuItem(value:item.$1,child:Text(item.$2))).toList(),
        onChanged:(value){if(value!=null)setState(()=>outfit=value);},
      ),
      const SizedBox(height:18),
      const FitHeading('Choose your environment'),
      const SizedBox(height:9),
      Wrap(spacing:8,runSpacing:8,children:scenes.map((scene)=>ChoiceChip(
        avatar:Icon(scene.$3,size:15,color:environment==scene.$1?Colors.white:_plum),
        label:Text(scene.$2),selected:environment==scene.$1,selectedColor:_plum,backgroundColor:AppConstants.elevatedSurface,
        labelStyle:TextStyle(color:environment==scene.$1?Colors.white:_ink,fontSize:10,fontWeight:FontWeight.w800),
        onSelected:(_)=>setState(()=>environment=scene.$1),
      )).toList()),
      const SizedBox(height:18),
      const FitHeading('Pose & movement'),
      const SizedBox(height:9),
      Wrap(spacing:8,runSpacing:8,children:poses.map((p)=>ChoiceChip(
        label:Text(p.$2),selected:pose==p.$1,selectedColor:_plum,backgroundColor:AppConstants.elevatedSurface,
        labelStyle:TextStyle(color:pose==p.$1?Colors.white:_ink,fontSize:10,fontWeight:FontWeight.w800),
        onSelected:(_)=>setState(()=>pose=p.$1),
      )).toList()),
      const SizedBox(height:18),
      const FitHeading('Garment colour'),
      const SizedBox(height:9),
      Wrap(spacing:12,children:colors.map((c)=>InkWell(
        onTap:()=>setState(()=>garmentColor=c),borderRadius:BorderRadius.circular(24),
        child:Container(width:36,height:36,decoration:BoxDecoration(color:c,shape:BoxShape.circle,border:Border.all(color:garmentColor==c?_gold:Colors.white,width:garmentColor==c?3:1)),child:garmentColor==c?const Icon(Icons.check_rounded,size:16,color:Colors.white):null),
      )).toList()),
      const SizedBox(height:18),
      const FitHeading('Model quality'),
      const SizedBox(height:8),
      SegmentedButton<String>(
        segments:const [ButtonSegment(value:'low',label:Text('Fast')),ButtonSegment(value:'medium',label:Text('Balanced')),ButtonSegment(value:'high',label:Text('High detail'))],
        selected:{quality},onSelectionChanged:(v)=>setState(()=>quality=v.first),
      ),
      const SizedBox(height:14),
      Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:const Color(0xFF33253D),borderRadius:BorderRadius.circular(16)),child:const Text(
        'Your character is the preview model. The selected style currently maps to the closest available Ara garment preset. Exact tailor uploads, garment-specific sizing and realistic cloth simulation require the dedicated garment-fitting integration.',
        style:TextStyle(color:_ink,fontSize:10,height:1.5),
      )),
    ]),
  );
}

class TailorsScreen extends StatefulWidget {
  const TailorsScreen({super.key});
  @override
  State<TailorsScreen> createState() => _TailorsScreenState();
}

class _TailorsScreenState extends State<TailorsScreen> {
  String area = 'All areas';

  @override
  Widget build(BuildContext context) => FitPage(
    title: 'Meet your maker.',
    subtitle: 'Discover verified designers and request a fitting appointment.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(22)),
          child: Row(
            children: [
              const Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('YOUR NEXT GREAT FIT', style: TextStyle(color: Color(0xFFD9B86C), fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w900)),
                  SizedBox(height: 8),
                  Text('Meet the hands behind the look.', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                  SizedBox(height: 5),
                  Text('Only approved designer profiles appear in this directory.', style: TextStyle(color: Colors.white70, fontSize: 11, height: 1.4)),
                ]),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.design_services_rounded, color: Color(0xFFD9B86C), size: 38),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(children: [
          const Expanded(child: FitHeading('Explore by area')),
          TextButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyBookingsScreen())),
            icon: const Icon(Icons.receipt_long_outlined, size: 16),
            label: const Text('My bookings'),
          ),
        ]),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ['All areas', 'Wuse', 'Garki', 'Karu', 'Lagos', 'Other'].map((item) => ChoiceChip(
            label: Text(item),
            selected: area == item,
            selectedColor: _plum,
            labelStyle: TextStyle(color: area == item ? Colors.white : _ink),
            onSelected: (_) => setState(() => area = item),
          )).toList(),
        ),
        const SizedBox(height: 16),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('tailors').where('isActive', isEqualTo: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const _DesignerEmptyState(icon: Icons.wifi_off_rounded, title: 'Designers unavailable', message: 'We could not load the verified designer directory. Check your connection and retry.');
            }
            if (!snapshot.hasData) return const Center(child: Padding(padding: EdgeInsets.all(28), child: CircularProgressIndicator()));
            final tailors = snapshot.data!.docs
              .map((doc) => TailorModel.fromMap({...doc.data(), 'id': doc.id}))
              .where((tailor) => tailor.isVerified && (area == 'All areas' || tailor.location.toLowerCase().contains(area.toLowerCase())))
              .toList()
              ..sort((a, b) => b.rating.compareTo(a.rating));
            if (tailors.isEmpty) {
              return _DesignerEmptyState(
                icon: Icons.design_services_outlined,
                title: 'No verified designers here yet',
                message: area == 'All areas'
                  ? 'New designer profiles will appear after FitCheck reviews and approves their applications.'
                  : 'Try another area or view all verified designers.',
                action: area == 'All areas' ? null : 'View all areas',
                onTap: area == 'All areas' ? null : () => setState(() => area = 'All areas'),
              );
            }
            return Column(children: tailors.map((tailor) => _LiveTailorCard(
              tailor: tailor,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TailorBookingScreen(tailor: tailor))),
            )).toList());
          },
        ),
      ],
    ),
  );
}

class _DesignerEmptyState extends StatelessWidget {
  const _DesignerEmptyState({required this.icon, required this.title, required this.message, this.action, this.onTap});
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
    child: Column(children: [
      Icon(icon, color: _plum, size: 34),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _ink)),
      const SizedBox(height: 6),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, height: 1.5, color: _muted)),
      if (action != null && onTap != null) ...[
        const SizedBox(height: 12),
        TextButton(onPressed: onTap, child: Text(action!)),
      ],
    ]),
  );
}

class _LiveTailorCard extends StatelessWidget {
  const _LiveTailorCard({required this.tailor, required this.onTap});
  final TailorModel tailor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF403249))),
    child: Row(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: tailor.photoUrl.isEmpty
          ? Container(width: 82, height: 96, color: const Color(0xFF3A2948), child: const Icon(Icons.person_outline_rounded, color: _plum, size: 34))
          : Image.network(tailor.photoUrl, width: 82, height: 96, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 82, height: 96, color: const Color(0xFF3A2948), child: const Icon(Icons.person_outline_rounded, color: _plum, size: 34))),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(tailor.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: _ink))),
          const Icon(Icons.verified_rounded, color: _plum, size: 16),
        ]),
        const SizedBox(height: 5),
        Text(tailor.location, style: const TextStyle(fontSize: 10, color: _muted)),
        if (tailor.specialties.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(tailor.specialties.join(' · '), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, color: _muted)),
        ],
        const SizedBox(height: 6),
        if (tailor.rating > 0) Row(children: [
          const Icon(Icons.star_rounded, color: _gold, size: 14),
          Text(' ${tailor.rating.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10)),
        ]),
        const SizedBox(height: 8),
        SizedBox(height: 34, child: FilledButton(onPressed: onTap, child: const Text('Request a fitting', style: TextStyle(fontSize: 10)))),
      ])),
    ]),
  );
}

class TailorBookingScreen extends StatefulWidget {
  const TailorBookingScreen({super.key, required this.tailor});
  final TailorModel tailor;

  @override
  State<TailorBookingScreen> createState() => _TailorBookingScreenState();
}

class _TailorBookingScreenState extends State<TailorBookingScreen> {
  DateTime appointment = DateTime.now().add(const Duration(days: 3));
  TimeOfDay time = const TimeOfDay(hour: 11, minute: 0);
  final quote = TextEditingController(text: '85000');
  bool shareMeasurements = false;
  bool saving = false;

  @override
  void dispose() {
    quote.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = int.tryParse(quote.text.trim());
    if (amount == null || amount < 1000) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid tailoring estimate of at least ₦1,000.')));
      return;
    }
    final current = FirebaseAuth.instance.currentUser;
    if (current == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sign in before requesting an appointment.')));
      return;
    }
    setState(() => saving = true);
    try {
      final scheduled = DateTime(appointment.year, appointment.month, appointment.day, time.hour, time.minute);
      await FirebaseFunctions.instanceFor(region: 'africa-south1').httpsCallable('createBooking').call({
        'tailorId': widget.tailor.id,
        'styleId': 'custom_tailoring_request',
        'appointmentAt': scheduled.toUtc().toIso8601String(),
        'quoteAmount': amount,
        'shareMeasurements': shareMeasurements,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your appointment request has been sent to the designer.')));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MyBookingsScreen()));
    } on FirebaseFunctionsException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message ?? 'Your booking could not be submitted.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Connection issue. Your request was not submitted. Please retry.')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FitPage(
    title: 'Let’s make it.',
    subtitle: 'Request a fitting with ${widget.tailor.name}. The designer must accept before you can pay.',
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _LiveTailorCard(tailor: widget.tailor, onTap: () {}),
      const SizedBox(height: 22),
      const FitHeading('Your appointment'),
      const SizedBox(height: 10),
      ListTile(
        tileColor: AppConstants.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        leading: const Icon(Icons.calendar_month_rounded, color: _plum),
        title: Text(DateFormat('EEE, d MMM yyyy').format(appointment)),
        trailing: TextButton(
          onPressed: () async {
            final selected = await showDatePicker(context: context, firstDate: DateTime.now().add(const Duration(days: 1)), lastDate: DateTime.now().add(const Duration(days: 180)), initialDate: appointment);
            if (selected != null) setState(() => appointment = selected);
          },
          child: const Text('Change'),
        ),
      ),
      const SizedBox(height: 8),
      ListTile(
        tileColor: AppConstants.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        leading: const Icon(Icons.schedule_rounded, color: _plum),
        title: Text(time.format(context)),
        trailing: TextButton(
          onPressed: () async {
            final selected = await showTimePicker(context: context, initialTime: time);
            if (selected != null) setState(() => time = selected);
          },
          child: const Text('Change'),
        ),
      ),
      const SizedBox(height: 20),
      const FitHeading('Estimated tailoring budget (NGN)'),
      const SizedBox(height: 8),
      TextField(
        controller: quote,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(prefixText: '₦ ', hintText: 'Enter your estimate'),
      ),
      const SizedBox(height: 14),
      CheckboxListTile(
        value: shareMeasurements,
        onChanged: (value) => setState(() => shareMeasurements = value ?? false),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text('Share my saved measurements with this designer', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        subtitle: const Text('Off by default. Only your saved measurement values are shared with this booking.', style: TextStyle(fontSize: 10, height: 1.4)),
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF33253D), borderRadius: BorderRadius.circular(16)),
        child: const Text('No payment is collected at this stage. FitCheck sends the request to the verified designer. Once accepted, you can pay the deposit securely through Paystack.', style: TextStyle(fontSize: 11, height: 1.5, color: _ink)),
      ),
      const SizedBox(height: 18),
      SizedBox(
        width: double.infinity,
        height: 54,
        child: FilledButton(
          onPressed: saving ? null : _submit,
          child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Send appointment request'),
        ),
      ),
    ]),
  );
}
