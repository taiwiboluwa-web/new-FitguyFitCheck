import 'dart:ui';
import 'package:flutter/material.dart';
import 'avatar_3d_viewer.dart';
import '../../core/constants/app_constants.dart';
import '../home/home_screen.dart';
import '../customer/tailor_directory_screen.dart';
import '../customer/fit_profile_screen.dart';

const _ink = AppConstants.primaryText;
const _plum = AppConstants.primary;
const _gold = AppConstants.gold;
const _muted = AppConstants.muted;
const _hero = 'https://images.unsplash.com/photo-1539109136881-3be0616acf4b?w=1000&q=88';

class FitCheckShell extends StatefulWidget {
  const FitCheckShell({super.key});
  @override State<FitCheckShell> createState() => _FitCheckShellState();
}
class _FitCheckShellState extends State<FitCheckShell> {
  int tab = 0;
  final pages = const [HomeScreen(), AvatarBuilderScreen(), VirtualTryOnScreen(), TailorDirectoryScreen(), FitProfileScreen()];
  @override Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    body: IndexedStack(index: tab, children: pages),
    bottomNavigationBar: SafeArea(minimum: const EdgeInsets.fromLTRB(18, 0, 18, 12), child: ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: Container(
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .88), borderRadius: BorderRadius.circular(25), border: Border.all(color: Colors.white), boxShadow: [BoxShadow(color: _ink.withValues(alpha: .1), blurRadius: 25, offset: const Offset(0, 9))]),
        child: NavigationBar(
          height: 72,
          selectedIndex: tab,
          onDestinationSelected: (v) => setState(() => tab = v),
          backgroundColor: Colors.transparent,
          indicatorColor: const Color(0xFFECE2EF),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Discover',
            ),
            NavigationDestination(
              icon: Icon(Icons.view_in_ar_outlined),
              selectedIcon: Icon(Icons.view_in_ar_rounded),
              label: 'My Twin',
            ),
            NavigationDestination(
              icon: Icon(Icons.checkroom_outlined),
              selectedIcon: Icon(Icons.checkroom_rounded),
              label: 'Try-on',
            ),
            NavigationDestination(
              icon: Icon(Icons.design_services_outlined),
              selectedIcon: Icon(Icons.design_services_rounded),
              label: 'Makers',
            ),
            NavigationDestination(
              icon: Icon(Icons.straighten_outlined),
              selectedIcon: Icon(Icons.straighten_rounded),
              label: 'Fit profile',
            ),
          ],
        ),
      )),
    )),
  );
}

class FitPage extends StatelessWidget {
  const FitPage({super.key, required this.title, required this.subtitle, required this.child});
  final String title, subtitle; final Widget child;
  @override Widget build(BuildContext context) => Scaffold(body: SafeArea(child: CustomScrollView(slivers: [
    SliverPadding(padding: const EdgeInsets.fromLTRB(22, 15, 22, 30), sliver: SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [InkWell(onTap: () => Navigator.maybePop(context), borderRadius: BorderRadius.circular(30), child: const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: _ink))), const Spacer(), const Text('FITCHECK STUDIO', style: TextStyle(fontSize: 9, letterSpacing: 2, color: _muted, fontWeight: FontWeight.w900)), const Spacer(), const SizedBox(width: 40)]),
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
class _Glass extends StatelessWidget {
  const _Glass({required this.child, this.padding = const EdgeInsets.all(14)});
  final Widget child; final EdgeInsets padding;
  @override Widget build(BuildContext c) => ClipRRect(borderRadius: BorderRadius.circular(20), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14), child: Container(padding: padding, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .76), border: Border.all(color: Colors.white.withValues(alpha: .9)), borderRadius: BorderRadius.circlass AvatarBuilderScreen extends StatefulWidget {
  const AvatarBuilderScreen({super.key});
  @override
  State<AvatarBuilderScreen> createState() => _AvatarBuilderScreenState();
}

class _AvatarBuilderScreenState extends State<AvatarBuilderScreen> {
  String bodyModel = 'Feminine';
  String shape = 'Balanced';
  int tone = 2;
  double height = 165;
  double shoulder = 42;
  double waist = 76;
  double hips = 102;

  static const tones = [
    Color(0xFFF3D0B5), Color(0xFFDCA783), Color(0xFFB97850),
    Color(0xFF8C5138), Color(0xFF573323),
  ];
  static const shapes = ['Slim', 'Balanced', 'Curvy', 'Athletic', 'Plus'];

  @override
  Widget build(BuildContext c) {
    final modelUrl = bodyModel == 'Masculine'
        ? const String.fromEnvironment(
            'FITCHECK_AVATAR_MASCULINE_MODEL_URL',
            defaultValue: 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CesiumMan/glTF-Binary/CesiumMan.glb',
          )
        : const String.fromEnvironment(
            'FITCHECK_AVATAR_FEMININE_MODEL_URL',
            defaultValue: 'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CesiumMan/glTF-Binary/CesiumMan.glb',
          );

    return FitPage(
      title: 'Your body. In 3D.',
      subtitle: 'Build a digital fit profile and inspect your avatar from every angle.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Avatar3DViewer(modelUrl: modelUrl),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.touch_app_rounded, size: 15, color: _plum),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Move your finger across the model to inspect the full 360° view.',
                  style: TextStyle(fontSize: 10, color: _muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          const FitHeading('Choose your avatar base'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 9,
            children: ['Feminine', 'Masculine'].map((item) => ChoiceChip(
              label: Text(item),
              selected: bodyModel == item,
              selectedColor: _plum,
              labelStyle: TextStyle(
                color: bodyModel == item ? Colors.white : _ink,
                fontWeight: FontWeight.w800,
              ),
              onSelected: (_) => setState(() => bodyModel = item),
            )).toList(),
          ),
          const SizedBox(height: 22),
          const FitHeading('Body silhouette'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: shapes.map((item) => ChoiceChip(
              label: Text(item),
              selected: shape == item,
              selectedColor: _plum,
              labelStyle: TextStyle(
                color: shape == item ? Colors.white : _ink,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (_) => setState(() => shape = item),
            )).toList(),
          ),
          const SizedBox(height: 22),
          const FitHeading('Skin tone'),
          const SizedBox(height: 12),
          Row(
            children: List.generate(tones.length, (i) => GestureDetector(
              onTap: () => setState(() => tone = i),
              child: Container(
                width: 42,
                height: 42,
                margin: const EdgeInsets.only(right: 13),
                decoration: BoxDecoration(
                  color: tones[i],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: tone == i ? _plum : Colors.white,
                    width: tone == i ? 3 : 1,
                  ),
                ),
                child: tone == i
                    ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                    : null,
              ),
            )),
          ),
          const SizedBox(height: 22),
          _avatarSlider('Height', height, 135, 205, 'cm',
              (v) => setState(() => height = v)),
          _avatarSlider('Shoulder width', shoulder, 30, 60, 'cm',
              (v) => setState(() => shoulder = v)),
          _avatarSlider('Waist', waist, 50, 140, 'cm',
              (v) => setState(() => waist = v)),
          _avatarSlider('Hips', hips, 60, 160, 'cm',
              (v) => setState(() => hips = v)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF0EAF1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_awesome_rounded, color: _plum, size: 18),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Avatar measurements and appearance controls are being prepared. '
                    'Automatic body reshaping requires the final rigged FitCheck model with morph targets.',
                    style: TextStyle(fontSize: 10, height: 1.45, color: _ink),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FitButton(
            'Save my avatar profile',
            () => ScaffoldMessenger.of(c).showSnackBar(
              const SnackBar(
                content: Text('Avatar profile preview is ready. Account storage will be connected with the backend.'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarSlider(
    String label,
    double value,
    double min,
    double max,
    String unit,
    ValueChanged<double> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w800, color: _ink,
                )),
              ),
              Text('${value.round()} $unit', style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w900, color: _plum,
              )),
            ],
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
            activeColor: _plum,
            inactiveColor: const Color(0xFFE5DDE8),
          ),
        ],
      ),
    );
  }
}

 for this demo.')))),
  ]));
}

class MeasurementsScreen extends StatefulWidget { const MeasurementsScreen({super.key}); @override State<MeasurementsScreen> createState() => _MeasurementsScreenState(); }
class _MeasurementsScreenState extends State<MeasurementsScreen> {
  bool inches = false;
  final fields = ['Bust','Waist','Hips','Shoulder','Arm length','Sleeve','Neck','Thigh','Inseam','Dress length'];
  final vals = ['92','76','102','38','58','23','34','58','76','105'];
  @override Widget build(BuildContext c) => FitPage(title: 'Made to fit you.',subtitle: 'A few precise details help your tailor create a beautiful fit.',child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
    Container(padding: const EdgeInsets.all(17),decoration: BoxDecoration(color: const Color(0xFFECE3EA),borderRadius: BorderRadius.circular(22)),child: Row(children: [Container(width: 72,height: 95,decoration: BoxDecoration(color: Colors.white.withValues(alpha: .7),borderRadius: BorderRadius.circular(17)),child: const Icon(Icons.accessibility_new_rounded,size: 56,color: _plum)),const SizedBox(width: 14),const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [Text('YOUR FIT PROFILE',style: TextStyle(fontSize: 9,letterSpacing: 1.4,color: _plum,fontWeight: FontWeight.w900)),SizedBox(height: 7),Text('Measurements that move with you.',style: TextStyle(fontSize: 16,height: 1.25,fontWeight: FontWeight.w900,color: _ink)),SizedBox(height: 5),Text('Update anytime as your fit changes.',style: TextStyle(fontSize: 11,color: _muted))]))])),
    const SizedBox(height: 23),Row(children: [const Expanded(child: FitHeading('Measurement details')),SegmentedButton<bool>(segments: const [ButtonSegment(value: false,label: Text('CM')),ButtonSegment(value: true,label: Text('IN'))],selected: {inches},onSelectionChanged: (v) => setState(() => inches = v.first))]),
    const SizedBox(height: 12),
    ...List.generate(fields.length,(i) => Padding(padding: const EdgeInsets.only(bottom: 9),child: Container(padding: const EdgeInsets.fromLTRB(14,3,12,3),decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(15),border: Border.all(color: const Color(0xFFEAE3DC))),child: Row(children: [Expanded(child: Text(fields[i],style: const TextStyle(fontWeight: FontWeight.w700,fontSize: 13))),SizedBox(width: 105,child: TextFormField(initialValue: vals[i],keyboardType: TextInputType.number,textAlign: TextAlign.end,decoration: InputDecoration(suffixText: inches ? 'in' : 'cm',border: InputBorder.none,filled: false,contentPadding: const EdgeInsets.symmetric(vertical: 10))))])))),
    FitButton('Save measurements',() => ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Measurements are ready to save when your account is connected.')))),
    const SizedBox(height: 12),const Center(child: Text('Private by design • Shared with your tailor only for an order',textAlign: TextAlign.center,style: TextStyle(fontSize: 10,color: _muted))),
  ]));
}

class VirtualTryOnScreen extends StatefulWidget { const VirtualTryOnScreen({super.key}); @override State<VirtualTryOnScreen> createState() => _VirtualTryOnScreenState(); }
class _VirtualTryOnScreenState extends State<VirtualTryOnScreen> {
  String fabric = 'Ankara'; Color colour = _plum;
  final colours = [_plum,Color(0xFFB85E70),Color(0xFF547B67),_gold,_ink];
  @override Widget build(BuildContext c) => FitPage(title: 'See the look.',subtitle: 'Explore fabrics and colour stories before choosing your tailor.',child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
    Container(height: 420,decoration: BoxDecoration(borderRadius: BorderRadius.circular(27),color: const Color(0xFFE8DFD8)),child: Stack(fit: StackFit.expand,children: [
      ClipRRect(borderRadius: BorderRadius.circular(27),child: Image.network(_hero,fit: BoxFit.cover,errorBuilder: (_,__,___) => const ColoredBox(color: Color(0xFFE8DFD8)))),
      DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(27),gradient: LinearGradient(begin: Alignment.topCenter,end: Alignment.bottomCenter,colors: [Colors.black.withValues(alpha: .2),Colors.transparent,Colors.black.withValues(alpha: .55)]))),
      const Positioned(top: 16,left: 16,child: _Glass(child: Text('STYLE LAB  /  01',style: TextStyle(fontSize: 9,fontWeight: FontWeight.w900,letterSpacing: 1.4)))),
      const Positioned(left: 19,bottom: 22,child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [Text('THE NEW\\nSILHOUETTE',style: TextStyle(color: Colors.white,fontSize: 25,height: 1.05,fontWeight: FontWeight.w900)),SizedBox(height: 6),Text('Your style, your signature.',style: TextStyle(color: Colors.white70,fontSize: 11))])),
    ])),
    const SizedBox(height: 23),const FitHeading('Choose a fabric'),const SizedBox(height: 12),
    Wrap(spacing: 8,children: ['Ankara','Lace','Aso-Oke'].map((x) => ChoiceChip(label: Text(x),selected: fabric == x,selectedColor: _plum,labelStyle: TextStyle(color: fabric == x ? Colors.white : _ink),onSelected: (_) => setState(() => fabric = x))).toList()),
    const SizedBox(height: 22),const FitHeading('Make it yours'),const SizedBox(height: 12),
    Row(children: colours.map((x) => GestureDetector(onTap: () => setState(() => colour = x),child: Container(width: 42,height: 42,margin: const EdgeInsets.only(right: 12),decoration: BoxDecoration(color: x,shape: BoxShape.circle,border: Border.all(color: colour == x ? _gold : Colors.white,width: colour == x ? 4 : 1))))).toList()),
    const SizedBox(height: 22),FitButton('Save this inspiration',() => ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Inspiration saved in this demo. Full virtual garment rendering is not enabled yet.')))),
    const SizedBox(height: 9),const Text('Editorial imagery is inspirational; body-mapped garment simulation is a future integration.',style: TextStyle(fontSize: 10,color: _muted)),
  ]));
}

class TailorsScreen extends StatefulWidget { const TailorsScreen({super.key}); @override State<TailorsScreen> createState() => _TailorsScreenState(); }
class _TailorsScreenState extends State<TailorsScreen> {
  String area = 'All areas';
  final tailors = const [
    ['Aduara Tailors','Wuse','4.9','₦45,000 – ₦120,000','Ankara • Asoebi','https://images.unsplash.com/photo-1551232864-3f0890e580d9?w=500&q=85'],
    ['GoldStitch Atelier','Garki','4.8','₦60,000 – ₦150,000','Bridal • Corporate','https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=500&q=85'],
    ['Kulture Stitches','Karu','4.7','₦35,000 – ₦95,000','Native • Modern wear','https://images.unsplash.com/photo-1529139574466-a303027c1d8b?w=500&q=85'],
  ];
  @override Widget build(BuildContext c) => FitPage(title: 'Meet your maker.',subtitle: 'Discover independent designers and tailors who bring your ideas to life.',child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
    Container(height: 190,decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),child: Stack(fit: StackFit.expand,children: [
      ClipRRect(borderRadius: BorderRadius.circular(24),child: Image.network(_hero,fit: BoxFit.cover,errorBuilder: (_,__,___) => const ColoredBox(color: Color(0xFFE9DFE9)))),
      DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(24),gradient: LinearGradient(colors: [Colors.black.withValues(alpha: .68),Colors.transparent],begin: Alignment.centerLeft,end: Alignment.centerRight))),
      const Positioned(left: 18,top: 22,bottom: 22,right: 95,child: Column(crossAxisAlignment: CrossAxisAlignment.start,mainAxisAlignment: MainAxisAlignment.center,children: [Text('LOCAL TALENT.\\nEXCEPTIONAL FIT.',style: TextStyle(color: Colors.white,fontWeight: FontWeight.w900,fontSize: 20,height: 1.15)),SizedBox(height: 8),Text('Find skilled hands close to you.',style: TextStyle(color: Colors.white70,fontSize: 11))])),
    ])),
    const SizedBox(height: 22),const FitHeading('Explore by area'),const SizedBox(height: 12),
    Wrap(spacing: 8,children: ['All areas','Wuse','Garki','Karu'].map((x) => ChoiceChip(label: Text(x),selected: area == x,selectedColor: _plum,labelStyle: TextStyle(color: area == x ? Colors.white : _ink),onSelected: (_) => setState(() => area = x))).toList()),
    const SizedBox(height: 22),const FitHeading('Recommended designers'),
    const SizedBox(height: 12),
    ...tailors.where((t) => area == 'All areas' || t[1] == area).map((t) => _TailorCard(tailor: t,onTap: () => Navigator.push(c,MaterialPageRoute(builder: (_) => TailorBookingScreen(t))))),
    const Text('Demo profiles and locations are illustrative, not verified live businesses.',style: TextStyle(fontSize: 10,color: _muted)),
  ]));
}
class _TailorCard extends StatelessWidget {
  const _TailorCard({required this.tailor,required this.onTap});
  final List<String> tailor; final VoidCallback onTap;
  @override Widget build(BuildContext c) => Container(margin: const EdgeInsets.only(bottom: 12),padding: const EdgeInsets.all(10),decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(20),border: Border.all(color: const Color(0xFFEAE3DC))),child: Row(children: [
    ClipRRect(borderRadius: BorderRadius.circular(14),child: Image.network(tailor[5],width: 88,height: 108,fit: BoxFit.cover,errorBuilder: (_,__,___) => Container(width: 88,height: 108,color: const Color(0xFFE9DFE9),child: const Icon(Icons.person,color: _plum,size: 34)))),
    const SizedBox(width: 12),Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      Row(children: [Expanded(child: Text(tailor[0],maxLines: 1,overflow: TextOverflow.ellipsis,style: const TextStyle(fontSize: 13,fontWeight: FontWeight.w900,color: _ink))),const Icon(Icons.verified_rounded,color: _plum,size: 15)]),
      const SizedBox(height: 5),Text(tailor[1] + ' • Abuja',style: const TextStyle(fontSize: 10,color: _muted)),
      const SizedBox(height: 6),Row(children: [const Icon(Icons.star_rounded,color: _gold,size: 15),Text(' ' + tailor[2] + '  ',style: const TextStyle(fontWeight: FontWeight.w900,fontSize: 11)),Text(tailor[4],style: const TextStyle(color: _muted,fontSize: 9))]),
      const SizedBox(height: 6),Text(tailor[3],style: const TextStyle(fontSize: 11,color: _plum,fontWeight: FontWeight.w900)),
      const SizedBox(height: 7),GestureDetector(onTap: onTap,child: const Row(children: [Text('View profile',style: TextStyle(fontSize: 11,fontWeight: FontWeight.w900)),SizedBox(width: 5),Icon(Icons.arrow_forward,size: 13)])),
    ])),
  ]));
}

class TailorBookingScreen extends StatefulWidget { const TailorBookingScreen(this.tailor,{super.key}); final List<String> tailor; @override State<TailorBookingScreen> createState() => _TailorBookingScreenState(); }
class _TailorBookingScreenState extends State<TailorBookingScreen> {
  DateTime date = DateTime.now().add(const Duration(days: 3)); final price = TextEditingController(text: '85000');
  @override void dispose(){price.dispose();super.dispose();}
  @override Widget build(BuildContext c) => FitPage(title: 'Let’s make it.',subtitle: 'Review your designer and request a fitting appointment.',child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
    _TailorCard(tailor: widget.tailor,onTap: () {}),
    const SizedBox(height: 22),const FitHeading('Your appointment'),const SizedBox(height: 10),
    Container(padding: const EdgeInsets.all(14),decoration: BoxDecoration(color: Colors.white,borderRadius: BorderRadius.circular(16),border: Border.all(color: const Color(0xFFEAE3DC))),child: Row(children: [const Icon(Icons.calendar_month_rounded,color: _plum),const SizedBox(width: 10),Expanded(child: Text(date.day.toString() + '/' + date.month.toString() + '/' + date.year.toString(),style: const TextStyle(fontWeight: FontWeight.w800))),TextButton(onPressed: () async {final d = await showDatePicker(context: c,firstDate: DateTime.now(),lastDate: DateTime.now().add(const Duration(days: 180)),initialDate: date);if(d != null)setState(()=>date=d);},child: const Text('Change'))])),
    const SizedBox(height: 22),const FitHeading('Estimated budget (NGN)'),const SizedBox(height: 8),TextField(controller: price,keyboardType: TextInputType.number,decoration: const InputDecoration(prefixText: '₦ ',hintText: 'Enter your budget')),
    const SizedBox(height: 22),FitButton('Continue to checkout',(){final n=int.tryParse(price.text) ?? 85000;Navigator.push(c,MaterialPageRoute(builder: (_)=>CheckoutScreen(widget.tailor[0],n)));}),
  ]));
}

class CheckoutScreen extends StatefulWidget { const CheckoutScreen(this.tailor,this.amount,{super.key}); final String tailor; final int amount; @override State<CheckoutScreen> createState()=>_CheckoutScreenState(); }
class _CheckoutScreenState extends State<CheckoutScreen> {
  String method='Paystack';
  String money(int n)=>'₦' + n.toString().replaceAllMapped(RegExp(r'\\B(?=(\\d{3})+(?!\\d))'),(m)=>',');
  Widget priceRow(String a,String b,{bool bold=false})=>Padding(padding: const EdgeInsets.symmetric(vertical: 8),child: Row(children:[Expanded(child:Text(a,style:TextStyle(fontWeight:bold?FontWeight.w900:FontWeight.w500,color:bold?_ink:_muted))),Text(b,style:TextStyle(fontWeight:FontWeight.w900,color:bold?_plum:_ink))]));
  @override Widget build(BuildContext c){final total=widget.amount+3500,deposit=(total/2).ceil();return FitPage(title:'One step closer.',subtitle:'Review your order details and preferred payment method.',child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Container(padding: const EdgeInsets.all(18),decoration: BoxDecoration(color:_ink,borderRadius:BorderRadius.circular(22)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('YOUR ORDER',style:TextStyle(color:Colors.white60,fontSize:9,letterSpacing:1.7,fontWeight:FontWeight.w900)),const SizedBox(height:10),Text(widget.tailor,style:const TextStyle(color:Colors.white,fontSize:19,fontWeight:FontWeight.w900)),const SizedBox(height:5),const Text('Custom tailoring • Appointment request',style:TextStyle(color:Colors.white70,fontSize:11)),const SizedBox(height:18),const Divider(color:Colors.white24),Row(children:[const Expanded(child:Text('TOTAL ESTIMATE',style:TextStyle(color:Colors.white70,fontSize:10,letterSpacing:1))),Text(money(total),style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w900))])])),
    const SizedBox(height:23),const FitHeading('Price breakdown'),priceRow('Tailoring estimate',money(widget.amount)),priceRow('FitCheck service fee',money(1500)),priceRow('Delivery estimate',money(2000)),const Divider(),priceRow('Total estimate',money(total),bold:true),
    Container(margin:const EdgeInsets.only(top:12),padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:const Color(0xFFECE3EA),borderRadius:BorderRadius.circular(17)),child:Row(children:[const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('PAY TODAY',style:TextStyle(fontSize:9,letterSpacing:1.2,color:_plum,fontWeight:FontWeight.w900)),SizedBox(height:5),Text('50% booking deposit',style:TextStyle(fontSize:11,color:_muted))])),Text(money(deposit),style:const TextStyle(fontSize:19,fontWeight:FontWeight.w900,color:_plum))])),
    const SizedBox(height:22),const FitHeading('Payment preference'),...['Paystack','Bank transfer','Cash on delivery'].map((x)=>RadioListTile<String>(value:x,groupValue:method,onChanged:(v)=>setState(()=>method=v!),activeColor:_plum,title:Text(x,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:13)),contentPadding:EdgeInsets.zero)),
    const SizedBox(height:10),FitButton('Continue • '+money(deposit),()=>showDialog(context:c,builder:(_)=>AlertDialog(title:const Text('Payment setup pending'),content:const Text('This is a UI preview. Live Paystack checkout will be enabled after backend and payment credentials are configured.'),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Got it'))]))),
    const SizedBox(height:10),const Center(child:Text('Secure payment flow will be connected in the integration phase.',style:TextStyle(fontSize:10,color:_muted))),
  ]));}
}
