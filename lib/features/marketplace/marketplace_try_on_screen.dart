import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/constants/app_constants.dart';

class MarketplaceTryOnScreen extends StatefulWidget {
  const MarketplaceTryOnScreen({super.key, required this.outfitId, required this.title, required this.garmentImageUrl});
  final String outfitId, title, garmentImageUrl;
  @override State<MarketplaceTryOnScreen> createState() => _MarketplaceTryOnScreenState();
}

class _MarketplaceTryOnScreenState extends State<MarketplaceTryOnScreen> {
  Timer? _poller;
  String? _jobId, _resultUrl, _error, _statusLabel;
  String? _jobKind;
  bool _busy = false, _needsAvatar = false, _avatarReady = false;

  @override void dispose() { _poller?.cancel(); super.dispose(); }

  Future<void> _generateAvatar() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; _resultUrl = null; _statusLabel = 'Preparing your private body reference…'; });
    try {
      final response = await FirebaseFunctions.instanceFor(region: 'africa-south1')
          .httpsCallable('generateMarketplaceAvatar').call();
      final data = Map<String, dynamic>.from(response.data as Map);
      _jobId = data['jobId'] as String;
      _jobKind = 'avatar';
      _avatarReady = false;
      _startPolling();
    } on FirebaseFunctionsException catch (error) {
      setState(() => _error = error.message ?? 'Your AI avatar could not be started.');
    } catch (_) {
      setState(() => _error = 'Could not start avatar generation. Please retry.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _startTryOn() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; _resultUrl = null; _statusLabel = 'Sending your outfit to the fitting studio…'; });
    try {
      final response = await FirebaseFunctions.instanceFor(region: 'africa-south1')
          .httpsCallable('startMarketplaceTryOn').call(<String, dynamic>{'outfitId': widget.outfitId});
      final data = Map<String, dynamic>.from(response.data as Map);
      _jobId = data['jobId'] as String;
      _jobKind = 'try_on';
      _startPolling();
    } on FirebaseFunctionsException catch (error) {
      final message = error.message ?? 'Virtual Try-On could not be started.';
      setState(() {
        _error = message;
        _needsAvatar = message.toLowerCase().contains('body reference') || message.toLowerCase().contains('body studio');
      });
    } catch (_) {
      setState(() => _error = 'Virtual Try-On could not be started. Check your connection and retry.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  void _startPolling() {
    _poller?.cancel();
    _poll();
    _poller = Timer.periodic(const Duration(seconds: 5), (_) => _poll());
  }

  Future<void> _poll() async {
    final id = _jobId;
    if (id == null || !mounted) return;
    try {
      final response = await FirebaseFunctions.instanceFor(region: 'africa-south1')
          .httpsCallable('getMarketplaceAiJob').call(<String, dynamic>{'jobId': id});
      final data = Map<String, dynamic>.from(response.data as Map);
      final status = data['status'] as String? ?? 'in_queue';
      if (!mounted) return;
      if (status == 'completed') {
        _poller?.cancel();
        final kind = data['kind'] as String? ?? _jobKind;
        setState(() {
          _statusLabel = kind == 'avatar' ? 'Your AI avatar is ready.' : 'Your virtual try-on is ready.';
          _resultUrl = data['resultImageUrl'] as String?;
          _avatarReady = kind == 'avatar';
          _jobId = null;
        });
      } else {
        setState(() => _statusLabel = status == 'in_progress' ? 'Rendering your look…' : 'Waiting for the fitting engine…');
      }
    } on FirebaseFunctionsException catch (error) {
      _poller?.cancel();
      if (mounted) setState(() { _error = error.message ?? 'The AI job could not be checked.'; _jobId = null; });
    } catch (_) {
      // Keep polling on temporary network failures; the job remains on the server.
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppConstants.background,
    appBar: AppBar(title: const Text('Virtual Try-On')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppConstants.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(borderRadius: BorderRadius.circular(16), child: widget.garmentImageUrl.isEmpty
            ? Container(height: 190, color: AppConstants.blush, width: double.infinity, child: const Icon(Icons.checkroom_rounded, size: 48))
            : Image.network(widget.garmentImageUrl, height: 220, width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(height: 190, color: AppConstants.blush, child: const Icon(Icons.image_not_supported_outlined)))),
          const SizedBox(height: 13),
          const Text('SELECTED DESIGN', style: TextStyle(fontSize: 8, letterSpacing: 1.4, fontWeight: FontWeight.w900, color: AppConstants.gold)),
          const SizedBox(height: 5),
          Text(widget.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
        ]),
      ),
      const SizedBox(height: 16),
      if (_resultUrl != null) ...[
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppConstants.gold)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_avatarReady ? 'YOUR AI AVATAR' : 'YOUR TRY-ON RESULT', style: const TextStyle(fontSize: 9, letterSpacing: 1.3, fontWeight: FontWeight.w900, color: AppConstants.gold)),
            const SizedBox(height: 10),
            ClipRRect(borderRadius: BorderRadius.circular(14), child: CachedNetworkImage(imageUrl: _resultUrl!, width: double.infinity, fit: BoxFit.contain,
              placeholder: (_, __) => const SizedBox(height: 220, child: Center(child: CircularProgressIndicator())),
              errorWidget: (_, __, ___) => const SizedBox(height: 160, child: Center(child: Text('This image could not be displayed.'))))),
          ]),
        ),
        const SizedBox(height: 14),
      ],
      if (_statusLabel != null && _jobId != null) Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppConstants.border)),
        child: Row(children: [
          const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 12),
          Expanded(child: Text(_statusLabel!, style: const TextStyle(fontSize: 11, color: AppConstants.primaryText))),
        ]),
      ),
      if (_statusLabel != null && _jobId == null) Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(_statusLabel!, style: const TextStyle(fontSize: 11, color: AppConstants.muted)),
      ),
      if (_error != null) Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: const Color(0xFFFFECEB), borderRadius: BorderRadius.circular(14)),
        child: Text(_error!, style: const TextStyle(fontSize: 11, height: 1.45, color: Color(0xFF8B2828))),
      ),
      const SizedBox(height: 14),
      SizedBox(height: 52, child: FilledButton.icon(
        onPressed: _busy || _jobId != null ? null : _startTryOn,
        icon: const Icon(Icons.checkroom_rounded),
        label: Text(_busy && _jobKind == 'try_on' ? 'Starting try-on…' : 'Try this outfit on my avatar'),
      )),
      const SizedBox(height: 9),
      SizedBox(height: 48, child: OutlinedButton.icon(
        onPressed: _busy || _jobId != null ? null : _generateAvatar,
        icon: const Icon(Icons.auto_awesome_rounded),
        label: Text(_avatarReady ? 'Regenerate my AI avatar' : 'Create / refresh my AI avatar'),
      )),
      const SizedBox(height: 13),
      const Text(
        'Your body-scan photo is processed privately through the server-side AI service. FLUX creates a visual avatar and FASHN applies the selected garment. These images are visual previews, not certified body measurements or a guarantee of exact garment fit.',
        style: TextStyle(fontSize: 10, height: 1.5, color: AppConstants.muted),
      ),
      const SizedBox(height: 6),
      const Text('Avatar generation requires a saved front-view body reference in Body Studio. Your images are saved to your private FitCheck account.', style: TextStyle(fontSize: 10, height: 1.5, color: AppConstants.muted)),
    ])),
  );
}
