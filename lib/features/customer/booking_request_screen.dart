import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../models/tailor_model.dart';
import '../../providers/app_providers.dart';

class BookingRequestScreen extends ConsumerStatefulWidget {
  const BookingRequestScreen({super.key, required this.tailor});
  final TailorModel tailor;

  @override
  ConsumerState<BookingRequestScreen> createState() => _BookingRequestScreenState();
}

class _BookingRequestScreenState extends ConsumerState<BookingRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brief = TextEditingController();
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _brief.dispose();
    super.dispose();
  }

  Future<void> _sendRequest() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) {
      setState(() => _error = 'Please sign in before sending a request.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      await ref.read(bookingRepositoryProvider).createRequest(
        customerId: user.uid,
        tailorId: widget.tailor.id,
        brief: _brief.text,
        requestedDate: _date,
      );
      if (mounted) setState(() => _sent = true);
    } on FirebaseException catch (e) {
      if (mounted) setState(() => _error = e.code == 'permission-denied'
          ? 'This maker is not currently accepting requests.'
          : 'Your request could not be sent. Please try again.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Your request could not be sent. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.background,
      appBar: AppBar(title: const Text('Booking enquiry')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          children: [
            Text(widget.tailor.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
            const SizedBox(height: 5),
            Text(widget.tailor.location, style: const TextStyle(color: AppConstants.muted, fontSize: 12)),
            const SizedBox(height: 20),
            if (_sent)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFFEAE3DC))),
                child: const Column(children: [
                  Icon(Icons.check_circle_rounded, color: AppConstants.primary, size: 42),
                  SizedBox(height: 12),
                  Text('Request sent', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AppConstants.primaryText)),
                  SizedBox(height: 7),
                  Text('Your enquiry is now with the maker. A quote and next steps will follow once they review your brief.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppConstants.muted, fontSize: 12, height: 1.5)),
                ]),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFECE3EA), borderRadius: BorderRadius.circular(18)),
                child: const Text('Tell the maker what you have in mind. Your measurements will not be shared at this stage; you can approve a fit-profile snapshot when accepting a quote.',
                    style: TextStyle(color: AppConstants.primaryText, fontSize: 12, height: 1.5)),
              ),
              const SizedBox(height: 22),
              Form(
                key: _formKey,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('YOUR DESIGN BRIEF', style: TextStyle(fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w900, color: AppConstants.muted)),
                  const SizedBox(height: 9),
                  TextFormField(
                    controller: _brief,
                    minLines: 5,
                    maxLines: 8,
                    maxLength: 1200,
                    decoration: const InputDecoration(
                      labelText: 'Describe the outfit you want',
                      hintText: 'Style, occasion, fabric ideas, colour, details…',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) => value == null || value.trim().length < 15
                        ? 'Add a little more detail (at least 15 characters).'
                        : null,
                  ),
                  const SizedBox(height: 18),
                  const Text('PREFERRED APPOINTMENT DATE', style: TextStyle(fontSize: 10, letterSpacing: 1.3, fontWeight: FontWeight.w900, color: AppConstants.muted)),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(color: AppConstants.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFEAE3DC))),
                    child: Row(children: [
                      const Icon(Icons.calendar_month_outlined, color: AppConstants.primary),
                      const SizedBox(width: 10),
                      Expanded(child: Text('${_date.day}/${_date.month}/${_date.year}', style: const TextStyle(fontWeight: FontWeight.w800))),
                      TextButton(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 180)),
                            initialDate: _date,
                          );
                          if (date != null) setState(() => _date = date);
                        },
                        child: const Text('Change'),
                      ),
                    ]),
                  ),
                ]),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
              ],
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _saving ? null : _sendRequest,
                  style: FilledButton.styleFrom(backgroundColor: AppConstants.primaryText, foregroundColor: Colors.white),
                  child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Send booking request', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
