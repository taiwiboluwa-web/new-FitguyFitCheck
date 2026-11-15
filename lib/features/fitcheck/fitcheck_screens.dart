import 'package:flutter/material.dart';
import '../home/home_screen.dart';

const purple = Color(0xFF4B0878);
const pink = Color(0xFFF18AAA);
const gold = Color(0xFFE4B84B);

class FitCheckShell extends StatefulWidget {
  const FitCheckShell({super.key});
  @override State<FitCheckShell> createState() => _FitCheckShellState();
}
class _FitCheckShellState extends State<FitCheckShell> {
  int tab = 0;
  final pages = const [HomeScreen(), AvatarBuilderScreen(), VirtualTryOnScreen(), TailorsScreen(), MeasurementsScreen()];
  @override Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: tab, children: pages),
    bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), backgroundColor: Colors.white, indicatorColor: pink.withValues(alpha: .2), destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.accessibility_new), label: 'Avatar'),
      NavigationDestination(icon: Icon(Icons.checkroom_outlined), label: 'Try-On'),
      NavigationDestination(icon: Icon(Icons.content_cut), label: 'Tailors'),
      NavigationDestination(icon: Icon(Icons.straighten), label: 'Measure'),
    ]),
  );
}
class FitPage extends StatelessWidget {
  const FitPage({super.key, required this.title, required this.subtitle, required this.child});
  final String title, subtitle; final Widget child;
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_ios_new, size: 18)), title: Text(title, style: const TextStyle(color: purple, fontWeight: FontWeight.w900))),
    body: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(subtitle, style: const TextStyle(color: Colors.black54)), const SizedBox(height: 20), child]))),
  );
}
class FitHeading extends StatelessWidget { const FitHeading(this.text, {super.key}); final String text; @override Widget build(BuildContext c) => Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: purple)); }
class FitButton extends StatelessWidget { const FitButton(this.text, this.onTap, {super.key}); final String text; final VoidCallback onTap; @override Widget build(BuildContext c) => SizedBox(width: double.infinity, height: 52, child: FilledButton(onPressed: onTap, style: FilledButton.styleFrom(backgroundColor: purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), child: Text(text))); }

class AvatarBuilderScreen extends StatefulWidget { const AvatarBuilderScreen({super.key}); @override State<AvatarBuilderScreen> createState() => _AvatarBuilderScreenState(); }
class _AvatarBuilderScreenState extends State<AvatarBuilderScreen> {
  String shape = 'Curvy'; int tone = 2; double height = 165;
  final shapes = ['Slim','Curvy','Plus','Tall','Petite'];
  final tones = [Color(0xFFF3D0B5),Color(0xFFDCA783),Color(0xFFB97850),Color(0xFF8C5138),Color(0xFF573323)];
  @override Widget build(BuildContext c) => FitPage(title: 'Avatar Builder', subtitle: 'Build a body profile to preview how styles may look on you.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const FitHeading('Body shape'), const SizedBox(height: 12),
    Wrap(spacing: 8, children: shapes.map((s) => ChoiceChip(label: Text(s), selected: shape == s, selectedColor: pink, onSelected: (_) => setState(() => shape = s))).toList()),
    const SizedBox(height: 22), const FitHeading('Skin tone'), const SizedBox(height: 12),
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(5, (i) => GestureDetector(onTap: () => setState(() => tone = i), child: Container(width: 42, height: 42, decoration: BoxDecoration(color: tones[i], shape: BoxShape.circle, border: Border.all(color: tone == i ? purple : Colors.white, width: tone == i ? 3 : 1)))))),
    const SizedBox(height: 22), const FitHeading('Avatar preview'), const SizedBox(height: 10),
    Container(height: 230, width: double.infinity, decoration: BoxDecoration(color: Color(0xFFF7F0E8), borderRadius: BorderRadius.circular(20)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.face_3, size: 52, color: tones[tone]), Icon(Icons.accessibility_new, size: 130, color: tones[tone]), Text(shape + ' • ' + height.round().toString() + ' cm', style: const TextStyle(color: purple, fontWeight: FontWeight.bold))])),
    const SizedBox(height: 18), Text('Height • ' + height.round().toString() + ' cm', style: const TextStyle(fontWeight: FontWeight.bold)),
    Slider(value: height, min: 135, max: 205, divisions: 70, activeColor: purple, onChanged: (v) => setState(() => height = v)),
    FitButton('Continue to measurements', () => Navigator.push(c, MaterialPageRoute(builder: (_) => const MeasurementsScreen()))),
  ]));
}

class MeasurementsScreen extends StatefulWidget { const MeasurementsScreen({super.key}); @override State<MeasurementsScreen> createState() => _MeasurementsScreenState(); }
class _MeasurementsScreenState extends State<MeasurementsScreen> {
  bool inches = false;
  final fields = ['Bust','Waist','Hips','Shoulder','Arm length','Sleeve','Neck','Thigh','Inseam','Dress length'];
  final vals = ['92','76','102','38','58','23','34','58','76','105'];
  @override Widget build(BuildContext c) => FitPage(title: 'My Measurements', subtitle: 'Add your measurements for a more accurate tailoring experience.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [const Expanded(child: FitHeading('Measurement profile')), SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('CM')), ButtonSegment(value: true, label: Text('IN'))], selected: {inches}, onSelectionChanged: (v) => setState(() => inches = v.first))]),
    const SizedBox(height: 12), Container(height: 145, decoration: BoxDecoration(color: Color(0xFFF7F0E8), borderRadius: BorderRadius.circular(18)), child: const Center(child: Icon(Icons.accessibility_new, size: 115, color: purple))),
    const SizedBox(height: 16),
    ...List.generate(fields.length, (i) => Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(children: [Expanded(child: Text(fields[i], style: const TextStyle(fontWeight: FontWeight.w700))), SizedBox(width: 115, child: TextFormField(initialValue: vals[i], keyboardType: TextInputType.number, textAlign: TextAlign.end, decoration: InputDecoration(suffixText: inches ? 'in' : 'cm', contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10))))]))),
    FitButton('Save measurements', () => ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Measurement form ready. Cloud saving will be connected later.')))),
    const SizedBox(height: 10), const Text('Your measurements are private and shared with a tailor only for an order.', style: TextStyle(fontSize: 11, color: Colors.black54)),
  ]));
}

class VirtualTryOnScreen extends StatefulWidget { const VirtualTryOnScreen({super.key}); @override State<VirtualTryOnScreen> createState() => _VirtualTryOnScreenState(); }
class _VirtualTryOnScreenState extends State<VirtualTryOnScreen> {
  Color colour = purple; String fabric = 'Ankara Mix Print';
  final colours = [purple,pink,Color(0xFF55A78B),Color(0xFFF0C64B),Colors.black];
  @override Widget build(BuildContext c) => FitPage(title: 'Virtual Try-On', subtitle: 'Explore fabrics and colours before choosing your tailor.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(height: 330, width: double.infinity, decoration: BoxDecoration(color: Color(0xFFF7F0E8), borderRadius: BorderRadius.circular(20)), child: Stack(alignment: Alignment.center, children: [const Positioned(top: 38, child: Icon(Icons.face_3, size: 65, color: Color(0xFFB97850))), Positioned(top: 100, child: Container(width: 155, height: 190, decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(48)), child: const Center(child: Icon(Icons.auto_awesome, color: Colors.white, size: 38)))), const Positioned(bottom: 12, child: Text('Outfit preview • concept view', style: TextStyle(fontSize: 11, color: Colors.black54)))])),
    const SizedBox(height: 20), const FitHeading('Choose a colour'), const SizedBox(height: 12),
    Row(children: colours.map((x) => GestureDetector(onTap: () => setState(() => colour = x), child: Container(width: 38, height: 38, margin: const EdgeInsets.only(right: 12), decoration: BoxDecoration(color: x, shape: BoxShape.circle, border: Border.all(color: colour == x ? gold : Colors.white, width: 4))))).toList()),
    const SizedBox(height: 20), const FitHeading('Select fabric'),
    Wrap(spacing: 8, children: ['Ankara Mix Print','Lace','Aso-Oke'].map((x) => ChoiceChip(label: Text(x), selected: fabric == x, selectedColor: pink, onSelected: (_) => setState(() => fabric = x))).toList()),
    const SizedBox(height: 18), FitButton('Save this look', () => ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Look preview ready. Cloud saving will be connected later.')))),
  ]));
}

class TailorsScreen extends StatefulWidget { const TailorsScreen({super.key}); @override State<TailorsScreen> createState() => _TailorsScreenState(); }
class _TailorsScreenState extends State<TailorsScreen> {
  String area = 'All areas';
  final tailors = const [['Aduara Tailors','Wuse','4.9','NGN 45,000 – 120,000','Ankara • Asoebi'],['GoldStitch Atelier','Garki','4.8','NGN 60,000 – 150,000','Bridal • Corporate'],['Kulture Stitches','Karu','4.7','NGN 35,000 – 95,000','Native • Modern wear']];
  @override Widget build(BuildContext c) => FitPage(title: 'Tailors in Abuja', subtitle: 'Find skilled fashion professionals near you.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Wrap(spacing: 7, children: ['All areas','Wuse','Garki','Karu'].map((x) => ChoiceChip(label: Text(x), selected: area == x, selectedColor: pink, onSelected: (_) => setState(() => area = x))).toList()),
    const SizedBox(height: 14),
    ...tailors.where((t) => area == 'All areas' || t[1] == area).map((t) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12), child: ListTile(contentPadding: const EdgeInsets.all(10), leading: Container(width: 54, height: 62, decoration: BoxDecoration(color: Color(0xFFF3E8DA), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.person, color: purple, size: 32)), title: Row(children: [Flexible(child: Text(t[0], style: const TextStyle(fontWeight: FontWeight.w900))), const Icon(Icons.verified, color: purple, size: 15)]), subtitle: Text(t[1] + ' • ★ ' + t[2] + '\n' + t[4] + '\n' + t[3]), trailing: IconButton(onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => TailorBookingScreen(t))), icon: const Icon(Icons.arrow_forward_ios, color: purple, size: 17))))),
  ]));
}

class TailorBookingScreen extends StatefulWidget { const TailorBookingScreen(this.tailor, {super.key}); final List<String> tailor; @override State<TailorBookingScreen> createState() => _TailorBookingScreenState(); }
class _TailorBookingScreenState extends State<TailorBookingScreen> {
  DateTime date = DateTime.now().add(const Duration(days: 3)); final price = TextEditingController(text: '85000');
  @override void dispose() { price.dispose(); super.dispose(); }
  @override Widget build(BuildContext c) => FitPage(title: 'Tailor Profile & Booking', subtitle: 'Review the tailor and request your fitting.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Container(height: 150, width: double.infinity, decoration: BoxDecoration(color: Color(0xFFF3E8DA), borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.storefront, size: 70, color: purple)),
    const SizedBox(height: 14), Text(widget.tailor[0], style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)), Text(widget.tailor[1] + ', Abuja • ★ ' + widget.tailor[2] + ' • Verified', style: const TextStyle(color: Colors.black54)),
    const SizedBox(height: 20), const FitHeading('Choose booking date'),
    OutlinedButton.icon(onPressed: () async { final d = await showDatePicker(context: c, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 180)), initialDate: date); if (d != null) setState(() => date = d); }, icon: const Icon(Icons.calendar_month), label: Text(date.day.toString() + '/' + date.month.toString() + '/' + date.year.toString())),
    const SizedBox(height: 15), const FitHeading('Estimated tailoring price (NGN)'), TextField(controller: price, keyboardType: TextInputType.number),
    const SizedBox(height: 20), FitButton('Continue to checkout', () { final n = int.tryParse(price.text) ?? 85000; Navigator.push(c, MaterialPageRoute(builder: (_) => CheckoutScreen(widget.tailor[0], n))); }),
  ]));
}

class CheckoutScreen extends StatefulWidget { const CheckoutScreen(this.tailor, this.amount, {super.key}); final String tailor; final int amount; @override State<CheckoutScreen> createState() => _CheckoutScreenState(); }
class _CheckoutScreenState extends State<CheckoutScreen> {
  String method = 'Paystack';
  String money(int n) => 'NGN ' + n.toString();
  Widget priceRow(String a, String b, {bool bold = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [Expanded(child: Text(a, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w500))), Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w900 : FontWeight.w600, color: bold ? purple : null))]));
  @override Widget build(BuildContext c) { final total = widget.amount + 3500, deposit = (total / 2).ceil(); return FitPage(title: 'Checkout', subtitle: 'Review your order and choose how you would like to pay.', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Card(color: Colors.white, elevation: 0, child: ListTile(leading: const Icon(Icons.checkroom, color: purple, size: 35), title: const Text('Order summary', style: TextStyle(fontWeight: FontWeight.w900)), subtitle: Text(widget.tailor))),
    const SizedBox(height: 18), const FitHeading('Price breakdown'), priceRow('Tailoring', money(widget.amount)), priceRow('FitCheck service fee', money(1500)), priceRow('Delivery', money(2000)), const Divider(),
    priceRow('Total', money(total), bold: true), priceRow('50% deposit now', money(deposit), bold: true), priceRow('Balance after delivery', money(total - deposit)),
    const SizedBox(height: 18), const FitHeading('Payment method'),
    ...['Paystack','Bank transfer','Cash on delivery'].map((x) => RadioListTile<String>(value: x, groupValue: method, onChanged: (v) => setState(() => method = v!), activeColor: purple, title: Text(x), contentPadding: EdgeInsets.zero)),
    FitButton('Pay deposit • ' + money(deposit), () => showDialog(context: c, builder: (_) => AlertDialog(title: const Text('Payment setup pending'), content: const Text('This is a UI preview. Live Paystack checkout will be enabled after the client provides backend billing access.'), actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))]))),
    const SizedBox(height: 10), const Center(child: Text('50% deposit • Balance after delivery', style: TextStyle(fontSize: 11, color: Colors.black54))),
  ])); }
}
