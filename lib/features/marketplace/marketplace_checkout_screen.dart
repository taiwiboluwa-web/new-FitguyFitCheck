import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';

class MarketplaceCheckoutScreen extends StatefulWidget {
  const MarketplaceCheckoutScreen({super.key, required this.itemType, required this.itemId, required this.title, required this.sellerName, required this.unitPriceNGN, required this.quantity, this.imageUrl = ''});
  final String itemType, itemId, title, sellerName, imageUrl;
  final int unitPriceNGN, quantity;
  @override State<MarketplaceCheckoutScreen> createState() => _MarketplaceCheckoutScreenState();
}

class _MarketplaceCheckoutScreenState extends State<MarketplaceCheckoutScreen> {
  final _email = TextEditingController(text: FirebaseAuth.instance.currentUser?.email ?? '');
  bool _shareMeasurements = false, _busy = false, _verified = false;
  String? _orderId, _reference, _authorizationUrl, _error;
  bool get _isOutfit => widget.itemType == 'outfit';
  int get _total => widget.unitPriceNGN * widget.quantity;
  int get _dueNow => _isOutfit ? (_total / 2).ceil() : _total;
  int get _balance => _total - _dueNow;
  String _money(int amount) => NumberFormat.currency(locale: 'en_NG', symbol: '₦', decimalDigits: 0).format(amount);
  @override void dispose() { _email.dispose(); super.dispose(); }

  Future<void> _startPayment() async {
    if (_busy || _verified) return;
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address for your Paystack receipt.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      if (_orderId == null) {
        final created = await FirebaseFunctions.instanceFor(region: 'africa-south1').httpsCallable('createMarketplaceOrder').call(<String, dynamic>{
          'itemType': widget.itemType, 'itemId': widget.itemId, 'quantity': widget.quantity, 'shareMeasurements': _shareMeasurements,
        });
        _orderId = (created.data as Map)['orderId'] as String;
      }
      final initialized = await FirebaseFunctions.instanceFor(region: 'africa-south1').httpsCallable('initializeMarketplacePayment').call(<String, dynamic>{
        'orderId': _orderId, 'email': email,
      });
      final data = Map<String, dynamic>.from(initialized.data as Map);
      _authorizationUrl = data['authorizationUrl'] as String?;
      _reference = data['reference'] as String?;
      if (_authorizationUrl == null || _authorizationUrl!.isEmpty) throw Exception('Paystack did not return a checkout link.');
      final opened = await launchUrl(Uri.parse(_authorizationUrl!), mode: LaunchMode.externalApplication);
      if (!opened) setState(() => _error = 'Your order is ready, but Paystack could not be opened. Tap Open Paystack to try again.');
    } on FirebaseFunctionsException catch (error) {
      setState(() => _error = error.message ?? 'Checkout could not be initialized.');
    } catch (error) {
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _openPaystackAgain() async {
    final link = _authorizationUrl;
    if (link == null) return;
    final opened = await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    if (!opened && mounted) setState(() => _error = 'Could not open Paystack. Check your browser and try again.');
  }

  Future<void> _verifyPayment() async {
    if (_busy || _orderId == null) return;
    setState(() { _busy = true; _error = null; });
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'africa-south1').httpsCallable('verifyMarketplacePayment').call(<String, dynamic>{'orderId': _orderId});
      final data = Map<String, dynamic>.from(result.data as Map);
      if (data['paymentStatus'] == 'paid') {
        setState(() => _verified = true);
      } else {
        setState(() => _error = 'Paystack has not confirmed this payment yet. Wait a moment and verify again.');
      }
    } on FirebaseFunctionsException catch (error) {
      setState(() => _error = error.message ?? 'Payment verification is still pending.');
    } catch (_) {
      setState(() => _error = 'We could not verify the payment. Check your connection and retry.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppConstants.background,
    appBar: AppBar(title: const Text('Secure checkout')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
      if (_verified) ...[
        Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(color: const Color(0xFFE8F4EC), borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFB7DCC3))), child: const Column(children: [
          Icon(Icons.check_circle_rounded, color: Color(0xFF287A45), size: 44), SizedBox(height: 12),
          Text('Payment confirmed', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Color(0xFF174C2C))),
          SizedBox(height: 6), Text('Your FitCheck order has been recorded. You can safely close this screen.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF315C40))),
        ])),
      ] else ...[
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppConstants.border)), child: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(14), child: widget.imageUrl.isEmpty
            ? Container(width: 82, height: 94, color: AppConstants.blush, child: const Icon(Icons.checkroom_rounded, size: 32))
            : Image.network(widget.imageUrl, width: 82, height: 94, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 82, height: 94, color: AppConstants.blush, child: const Icon(Icons.image_not_supported_outlined)))),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.itemType == 'outfit' ? 'CUSTOM OUTFIT' : 'TAILORING SUPPLY', style: const TextStyle(fontSize: 8, letterSpacing: 1.4, fontWeight: FontWeight.w900, color: AppConstants.gold)),
            const SizedBox(height: 6), Text(widget.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
            const SizedBox(height: 5), Text('Sold by \${widget.sellerName}', style: const TextStyle(fontSize: 11, color: AppConstants.muted)),
            const SizedBox(height: 5), Text('Quantity: \${widget.quantity}', style: const TextStyle(fontSize: 10, color: AppConstants.muted)),
          ])),
        ])),
        const SizedBox(height: 18),
        _summaryRow('Item total', _money(_total)),
        if (_isOutfit) ...[
          const SizedBox(height: 10), _summaryRow('Booking deposit (50%)', _money(_dueNow), strong: true),
          const SizedBox(height: 8), _summaryRow('Remaining balance', _money(_balance)),
          const SizedBox(height: 8), const Text('The remaining balance is payable to the designer at the agreed production milestone. It is not charged in this checkout.', style: TextStyle(fontSize: 10, height: 1.45, color: AppConstants.muted)),
        ] else ...[
          const SizedBox(height: 10), _summaryRow('Payment due now', _money(_dueNow), strong: true),
        ],
        const Divider(height: 28),
        _summaryRow('Total to pay now', _money(_dueNow), strong: true, large: true),
        const SizedBox(height: 18),
        Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: AppConstants.border)), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('FITCHECK MARKETPLACE SETTLEMENT', style: TextStyle(fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w900, color: AppConstants.gold)),
          SizedBox(height: 8), Text('80% seller payout · 20% BlueHaven Studios platform commission', style: TextStyle(fontSize: 12, height: 1.45, fontWeight: FontWeight.w800, color: AppConstants.primaryText)),
          SizedBox(height: 5), Text('The seller’s Paystack subaccount must be configured with a 20% percentage charge for this split to apply.', style: TextStyle(fontSize: 10, height: 1.45, color: AppConstants.muted)),
        ])),
        if (_isOutfit) CheckboxListTile(
          value: _shareMeasurements, onChanged: _busy ? null : (value) => setState(() => _shareMeasurements = value ?? false),
          contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Share my saved measurements with this designer', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
          subtitle: const Text('Your measurements are private unless you explicitly approve sharing them for this order.', style: TextStyle(fontSize: 10, height: 1.4)),
        ),
        const SizedBox(height: 12),
        TextField(controller: _email, keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email], decoration: const InputDecoration(labelText: 'Email for payment receipt', prefixIcon: Icon(Icons.email_outlined))),
        if (_error != null) ...[const SizedBox(height: 12), Text(_error!, style: const TextStyle(fontSize: 11, color: Colors.red, height: 1.4))],
        const SizedBox(height: 20),
        SizedBox(height: 54, child: FilledButton(
          onPressed: _busy ? null : _startPayment,
          child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text((_orderId == null ? 'Continue to Paystack · ' : 'Continue payment · ') + _money(_dueNow)),
        )),
        if (_authorizationUrl != null) ...[
          const SizedBox(height: 8), OutlinedButton(onPressed: _busy ? null : _openPaystackAgain, child: const Text('Open Paystack again')),
          const SizedBox(height: 6), SizedBox(height: 48, child: OutlinedButton.icon(onPressed: _busy ? null : _verifyPayment, icon: const Icon(Icons.verified_outlined), label: const Text('I have paid — verify payment'))),
          if (_reference != null) ...[const SizedBox(height: 8), SelectableText('Payment reference: $_reference', style: const TextStyle(fontSize: 9, color: AppConstants.muted))],
        ],
      ],
    ])),
  );

  Widget _summaryRow(String label, String value, {bool strong = false, bool large = false}) => Row(children: [
    Expanded(child: Text(label, style: TextStyle(fontSize: large ? 13 : 11, fontWeight: strong ? FontWeight.w900 : FontWeight.w500, color: AppConstants.muted))),
    Text(value, style: TextStyle(fontSize: large ? 19 : 12, fontWeight: strong ? FontWeight.w900 : FontWeight.w700, color: AppConstants.primaryText)),
  ]);
}
