import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/booking_models.dart';
import '../services/app_settings.dart';
import '../services/cinema_data.dart';
import '../services/db_service.dart';
import '../theme.dart';
import '../widgets/booking_widgets.dart';
import 'ticket_screen.dart';

enum PayMethod { visa, mastercard, qicard, zaincash, fastpay, fib, cash }

extension PayMethodX on PayMethod {
  String get label => switch (this) {
        PayMethod.visa => 'Visa',
        PayMethod.mastercard => 'Mastercard',
        PayMethod.qicard => 'Qi Card',
        PayMethod.zaincash => 'ZainCash',
        PayMethod.fastpay => 'FastPay',
        PayMethod.fib => 'FIB',
        PayMethod.cash => 'Pay at cinema',
      };
  String get shortLabel => this == PayMethod.cash ? 'At cinema' : label;
  bool get isCard =>
      this == PayMethod.visa ||
      this == PayMethod.mastercard ||
      this == PayMethod.qicard;
  bool get isWallet =>
      this == PayMethod.zaincash ||
      this == PayMethod.fastpay ||
      this == PayMethod.fib;
}

class PaymentScreen extends StatefulWidget {
  final BookingDraft draft;
  const PaymentScreen(this.draft, {super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _form = GlobalKey<FormState>();
  PayMethod _method = PayMethod.visa;
  late final TextEditingController _holder =
      TextEditingController(text: widget.draft.contactName);
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  late final TextEditingController _phone =
      TextEditingController(text: AppSettings.instance.phone);
  bool _busy = false;
  int _balance = 0;
  bool _usePoints = false;

  @override
  void initState() {
    super.initState();
    widget.draft.clearPoints();
    DbService.instance.pointsInfo().then((info) {
      if (mounted) setState(() => _balance = info.balance);
    });
  }

  void _togglePoints(bool v) {
    setState(() {
      _usePoints = v;
      if (v) {
        widget.draft.applyPoints(_balance);
      } else {
        widget.draft.clearPoints();
      }
    });
  }

  // ---------------- validation ----------------

  bool _luhn(String n) {
    var sum = 0;
    var alt = false;
    for (var i = n.length - 1; i >= 0; i--) {
      var d = int.parse(n[i]);
      if (alt) {
        d *= 2;
        if (d > 9) d -= 9;
      }
      sum += d;
      alt = !alt;
    }
    return sum % 10 == 0;
  }

  bool _brandOk(String n) {
    if (_method == PayMethod.visa) return n.startsWith('4');
    final p2 = int.tryParse(n.substring(0, 2)) ?? 0;
    final p4 = int.tryParse(n.substring(0, 4)) ?? 0;
    return (p2 >= 51 && p2 <= 55) || (p4 >= 2221 && p4 <= 2720);
  }

  String? _numberCheck(String? v) {
    final n = (v ?? '').replaceAll(' ', '');
    if (n.length != 16) return 'Card number must be 16 digits';
    if (_method == PayMethod.qicard) return null;
    if (!_brandOk(n)) return 'This is not a ${_method.label} card number';
    if (!_luhn(n)) return 'Invalid card number';
    return null;
  }

  String? _expiryCheck(String? v) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(v ?? '');
    if (m == null) return 'Use MM/YY';
    final month = int.parse(m.group(1)!);
    final year = 2000 + int.parse(m.group(2)!);
    if (month < 1 || month > 12) return 'Invalid month';
    final now = DateTime.now();
    if (year < now.year || (year == now.year && month < now.month)) {
      return 'Card has expired';
    }
    return null;
  }

  String? _phoneCheck(String? v) {
    final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
    return (d.length < 10 || d.length > 13) ? 'Enter a valid phone number' : null;
  }

  // ---------------- wallet approval (demo) ----------------

  Future<bool?> _otp() {
    final c = TextEditingController();
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text('Approve ${_method.label} payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                'We sent a 6-digit code to ${_phone.text}. (Demo: enter any 6 digits.)'),
            const SizedBox(height: 14),
            TextField(
              controller: c,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 22, letterSpacing: 6),
              decoration:
                  const InputDecoration(counterText: '', hintText: '••••••'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (c.text.length == 6) Navigator.pop(ctx, true);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  // ---------------- pay ----------------

  Future<void> _pay() async {
    final m = _method;
    if (m != PayMethod.cash && !_form.currentState!.validate()) return;
    if (m.isWallet) {
      final ok = await _otp();
      if (ok != true) return;
    }
    setState(() => _busy = true);
    // Simulated payment. A real app would call the payment provider here.
    await Future.delayed(const Duration(milliseconds: 1600));
    try {
      var last4 = '';
      if (m.isCard) {
        final digits = _number.text.replaceAll(' ', '');
        last4 = digits.substring(digits.length - 4);
      } else if (m.isWallet) {
        final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
        last4 = digits.substring(digits.length - 4);
      }
      final b = await DbService.instance.createBooking(
        draft: widget.draft,
        payMethod: m.label,
        last4: last4,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => TicketScreen(b, justBooked: true)),
        (r) => r.isFirst,
      );
    } on SeatTakenException {
      if (!mounted) return;
      setState(() => _busy = false);
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Seats no longer available'),
          content: const Text(
              'Someone just booked one of your seats. Please choose different seats. You have not been charged.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Choose seats')),
          ],
        ),
      );
      if (mounted) {
        Navigator.popUntil(
            context, (r) => r.settings.name == 'seats' || r.isFirst);
      }
    } on NotEnoughPointsException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _usePoints = false;
        widget.draft.clearPoints();
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Your points balance changed. Please try again.')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Something went wrong. Please try again.')));
    }
  }

  // ---------------- UI ----------------

  Widget _pointsCard(BookingDraft d, ColorScheme cs) {
    final canUse = _balance >= BookingDraft.pointsPerDollar && d.snacksTotal > 0;
    final sub = canUse
        ? 'You have $_balance pts • ${BookingDraft.pointsPerDollar} pts = \$1 off snacks'
        : d.snacksTotal == 0
            ? 'Add snacks to use your $_balance points'
            : 'You have $_balance points (${BookingDraft.pointsPerDollar} needed to redeem)';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: _usePoints ? cs.primary : cs.onSurface.withValues(alpha: 0.08),
            width: _usePoints ? 1.6 : 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('🍿', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Popcorn Points',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  Text(sub,
                      style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.65))),
                ],
              ),
            ),
            Switch(value: _usePoints, onChanged: canUse ? _togglePoints : null),
          ]),
          const SizedBox(height: 6),
          Text('You will earn ${d.pointsEarned} points with this order.',
              style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF2ECC71),
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _demoNote(ColorScheme cs) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(children: [
          Icon(Icons.lock_outline,
              size: 16, color: cs.onSurface.withValues(alpha: 0.6)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
                'Demo payment: no real charge is made, and only the last 4 digits are saved.',
                style: TextStyle(
                    fontSize: 12, color: cs.onSurface.withValues(alpha: 0.6))),
          ),
        ]),
      );

  List<Widget> _cardFields(ColorScheme cs) => [
        TextFormField(
          controller: _holder,
          textCapitalization: TextCapitalization.words,
          validator: (v) => (v == null || v.trim().length < 2)
              ? 'Enter the name on the card'
              : null,
          decoration: inputDeco(context, 'Name on card', Icons.person_outline),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _number,
          keyboardType: TextInputType.number,
          inputFormatters: [_CardNumberFormatter()],
          validator: _numberCheck,
          decoration: inputDeco(context, 'Card number', Icons.credit_card),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _expiry,
                keyboardType: TextInputType.number,
                inputFormatters: [_ExpiryFormatter()],
                validator: _expiryCheck,
                decoration: inputDeco(
                    context, 'MM/YY', Icons.calendar_today_outlined),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _cvv,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) =>
                    (v == null || v.length < 3) ? 'Invalid CVV' : null,
                decoration: inputDeco(context, 'CVV', Icons.lock_outline),
              ),
            ),
          ],
        ),
        _demoNote(cs),
      ];

  List<Widget> _walletFields(ColorScheme cs) => [
        TextFormField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
          validator: _phoneCheck,
          decoration:
              inputDeco(context, 'Wallet phone number', Icons.phone_android),
        ),
        const SizedBox(height: 10),
        Text('You will get a request in your wallet app to approve the payment.',
            style: TextStyle(
                fontSize: 12, color: cs.onSurface.withValues(alpha: 0.65))),
        _demoNote(cs),
      ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = widget.draft;
    final cash = _method == PayMethod.cash;

    return Scaffold(
      appBar: flowAppBar(context, 'Payment'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        children: [
          ShowtimeHeader(d.showtime, seats: d.seats),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
            ),
            child: Column(
              children: [
                KeyValueRow(
                    'Tickets (${d.seats.length} × ${money(d.showtime.hall.price)})',
                    money(d.ticketsTotal)),
                for (final e in d.cart.entries)
                  KeyValueRow(
                      '${CinemaData.snackById(e.key).name} × ${e.value}',
                      money(CinemaData.snackById(e.key).price * e.value)),
                KeyValueRow('Online booking fee', money(d.fee)),
                if (d.discount > 0)
                  KeyValueRow('Popcorn Points (−${d.pointsUsed} pts)',
                      '−${money(d.discount)}'),
                Divider(color: cs.onSurface.withValues(alpha: 0.1)),
                KeyValueRow('Total', money(d.total), bold: true),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _pointsCard(d, cs),
          const SizedBox(height: 24),
          Text('Payment method', style: AppTheme.serif(22, cs.onSurface)),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 20) / 3;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [for (final m in PayMethod.values) _tile(m, cs, w)],
            );
          }),
          const SizedBox(height: 18),
          if (cash)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                  'Your seats are reserved. Pay at the cinema counter at least 20 minutes before the show, or the reservation may be released.',
                  style: TextStyle(height: 1.4)),
            )
          else
            Form(
              key: _form,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                children:
                    _method.isCard ? _cardFields(cs) : _walletFields(cs),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        info: Row(children: [
          const Text('Total', style: TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(money(d.total),
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ]),
        label: cash ? 'Reserve Seats' : 'Pay ${money(d.total)}',
        busy: _busy,
        onTap: _pay,
      ),
    );
  }

  Widget _tile(PayMethod m, ColorScheme cs, double w) {
    final sel = _method == m;
    return GestureDetector(
      onTap: () => setState(() => _method = m),
      child: Container(
        width: w,
        height: 84,
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: sel ? cs.primary : cs.onSurface.withValues(alpha: 0.1),
              width: sel ? 2 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _logo(m),
            const SizedBox(height: 8),
            Text(m.shortLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }

  Widget _badge(String t, Color c) => Container(
        width: 44,
        height: 26,
        alignment: Alignment.center,
        decoration:
            BoxDecoration(color: c, borderRadius: BorderRadius.circular(8)),
        child: Text(t,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
      );

  Widget _logo(PayMethod m) {
    switch (m) {
      case PayMethod.visa:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(6)),
          child: const Text('VISA',
              style: TextStyle(
                  color: Color(0xFF1A1F71),
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  fontSize: 14)),
        );
      case PayMethod.mastercard:
        return SizedBox(
          width: 38,
          height: 24,
          child: Stack(children: [
            Positioned(
              left: 0,
              child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                      color: Color(0xFFEB001B), shape: BoxShape.circle)),
            ),
            Positioned(
              right: 0,
              child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                      color: const Color(0xFFF79E1B).withValues(alpha: 0.9),
                      shape: BoxShape.circle)),
            ),
          ]),
        );
      case PayMethod.qicard:
        return _badge('Qi', const Color(0xFF1B8A5A));
      case PayMethod.zaincash:
        return _badge('ZC', const Color(0xFF6A3D9A));
      case PayMethod.fastpay:
        return _badge('FP', const Color(0xFF1E88E5));
      case PayMethod.fib:
        return _badge('FIB', const Color(0xFF8E1220));
      case PayMethod.cash:
        return const Icon(Icons.storefront_outlined, size: 24);
    }
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 16) digits = digits.substring(0, 16);
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(digits[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 4) digits = digits.substring(0, 4);
    final text = digits.length > 2
        ? '${digits.substring(0, 2)}/${digits.substring(2)}'
        : digits;
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}