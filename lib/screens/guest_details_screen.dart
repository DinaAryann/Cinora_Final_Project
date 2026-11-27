import 'package:flutter/material.dart' hide Text;
import 'package:cinora/widgets/cinora_text.dart';
import 'package:flutter/services.dart';
import '../services/cinema_data.dart';
import '../services/user_session.dart';
import '../theme.dart';
import '../widgets/booking_widgets.dart';
import 'snacks_screen.dart';
import '../models/booking_models.dart';
import '../services/app_settings.dart';

class GuestDetailsScreen extends StatefulWidget {
  final BookingDraft draft;
  const GuestDetailsScreen(this.draft, {super.key});

  @override
  State<GuestDetailsScreen> createState() => _GuestDetailsScreenState();
}

class _GuestDetailsScreenState extends State<GuestDetailsScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
      text: UserSession.name == 'Guest' ? '' : UserSession.name);
    late final TextEditingController _phone =
      TextEditingController(text: AppSettings.instance.phone);
  late final Map<String, TextEditingController> _holders = {
    for (final s in widget.draft.seats) s: TextEditingController()
  };

  @override
  void initState() {
    super.initState();
    _holders[widget.draft.seats.first]!.text = _name.text;
  }

  String? _nameCheck(String? v) =>
      (v == null || v.trim().length < 2) ? 'Enter a valid name' : null;

  String? _phoneCheck(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
    return (digits.length < 7 || digits.length > 15)
        ? 'Enter a valid phone number'
        : null;
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    final d = widget.draft;
    d.contactName = _name.text.trim();
    d.contactPhone = _phone.text.trim();
    d.holders.clear();
    for (final s in d.seats) {
      d.holders[s] =
          d.seats.length == 1 ? d.contactName : _holders[s]!.text.trim();
    }
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => SnacksScreen(d)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = widget.draft;
    final multi = d.seats.length > 1;
    Widget gap() => const SizedBox(height: 14);

    return Scaffold(
      appBar: flowAppBar(context, 'Guest Details'),
      body: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          children: [
            ShowtimeHeader(d.showtime, seats: d.seats),
            const SizedBox(height: 22),
            Text('Contact', style: AppTheme.serif(22, cs.onSurface)),
            const SizedBox(height: 4),
            Text('Tickets are saved to ${UserSession.email.isEmpty ? 'your account' : UserSession.email}.',
                style: TextStyle(
                    fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              validator: _nameCheck,
              decoration:
                  inputDeco(context, 'Full name', Icons.person_outline),
            ),
            gap(),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))
              ],
              validator: _phoneCheck,
              decoration:
                  inputDeco(context, 'Phone number', Icons.phone_outlined),
            ),
            if (multi) ...[
              const SizedBox(height: 26),
              Row(children: [
                Text('Ticket holders', style: AppTheme.serif(22, cs.onSurface)),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() {
                    for (final c in _holders.values) {
                      c.text = _name.text;
                    }
                  }),
                  child: const Text('Use my name for all'),
                ),
              ]),
              const SizedBox(height: 4),
              Text('Enter the name for each of your ${d.seats.length} tickets.',
                  style: TextStyle(
                      fontSize: 13,
                      color: cs.onSurface.withValues(alpha: 0.6))),
              const SizedBox(height: 12),
              for (final s in d.seats) ...[
                TextFormField(
                  controller: _holders[s],
                  textCapitalization: TextCapitalization.words,
                  validator: _nameCheck,
                  decoration: inputDeco(
                      context, 'Seat $s • guest name', Icons.event_seat_outlined),
                ),
                gap(),
              ],
            ],
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        info: Row(children: [
          Text('${d.seats.length} ticket${multi ? 's' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(money(d.ticketsTotal),
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ]),
        label: 'Continue',
        onTap: _next,
      ),
    );
  }
}