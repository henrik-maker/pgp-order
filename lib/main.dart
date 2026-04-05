// ============================================================
// PGP Order Flow — Flutter Web + Firebase Cloud Functions
// ============================================================

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const OrderApp());
}

// ─── App ─────────────────────────────────────────────────────
class OrderApp extends StatelessWidget {
  const OrderApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PGP Order',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF185FA5)),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDDDDDD))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFFDDDDDD))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF185FA5), width: 2)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
      home: const OrderFlow(),
    );
  }
}

// ─── Functions Helper ─────────────────────────────────────────
FirebaseFunctions get _functions =>
    FirebaseFunctions.instanceFor(region: 'europe-west1');

// ─── Order State ──────────────────────────────────────────────
class OrderState {
  String? productType;
  bool skattebox = false;
  String? bank;
  String email = '';
  String companyName = '';
  String orgNumber = '';
  String address = '';
  String postalCode = '';
  String city = '';
  String deliveryAddress = '';
  String deliveryPostalCode = '';
  String deliveryCity = '';
  bool sameAsAbove = true;
  String? existingUid;

  int get terminalPrice => 190;
  int get skatteboxPrice => skattebox ? 160 : 0;
  int get total => terminalPrice + skatteboxPrice;

  Future<void> lookupCustomer(String emailInput) async {
    final result = await _functions
        .httpsCallable('lookupCustomer')
        .call({'email': emailInput.trim().toLowerCase()});

    final data = result.data as Map<dynamic, dynamic>;
    if (data['found'] == true) {
      existingUid = data['uid'];
      companyName = data['companyName'] ?? '';
      orgNumber = data['orgNumber'] ?? '';
      address = data['address'] ?? '';
      postalCode = data['postalCode'] ?? '';
      city = data['city'] ?? '';
      deliveryAddress = data['deliveryAddress'] ?? '';
      deliveryPostalCode = data['deliveryPostalCode'] ?? '';
      deliveryCity = data['deliveryCity'] ?? '';
      if (deliveryAddress.isNotEmpty) sameAsAbove = false;
    }
  }

  Future<String> saveOrder() async {
    final result = await _functions
        .httpsCallable('createOrder')
        .call({
      'email': email.trim().toLowerCase(),
      'existingUid': existingUid,
      'companyName': companyName,
      'orgNumber': orgNumber,
      'address': address,
      'postalCode': postalCode,
      'city': city,
      'deliveryAddress': deliveryAddress,
      'deliveryPostalCode': deliveryPostalCode,
      'deliveryCity': deliveryCity,
      'sameAsAbove': sameAsAbove,
      'productType': productType,
      'skattebox': skattebox,
      'bank': bank,
      'terminalPrice': terminalPrice,
      'skatteboxPrice': skatteboxPrice,
      'total': total,
    });

    final data = result.data as Map<dynamic, dynamic>;
    return data['orderNumber'] as String;
  }
}

// ─── Order Flow ───────────────────────────────────────────────
class OrderFlow extends StatefulWidget {
  const OrderFlow({super.key});
  @override
  State<OrderFlow> createState() => _OrderFlowState();
}

class _OrderFlowState extends State<OrderFlow> {
  int _step = 0;
  final _order = OrderState();
  String _orderNumber = '';

  void _next() => setState(() => _step++);
  void _back() => setState(() => _step--);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(children: [
              _Header(step: _step),
              const SizedBox(height: 32),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _buildStep(),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return Step1ProductType(order: _order, onNext: (type) {
          setState(() { _order.productType = type; _step = 1; });
        });
      case 1:
        return Step2Configure(order: _order, onNext: _next, onBack: _back, onChanged: () => setState(() {}));
      case 2:
        return Step3Email(order: _order, onNext: _next, onBack: _back, onChanged: () => setState(() {}));
      case 3:
        return Step4Address(order: _order, onNext: _next, onBack: _back, onChanged: () => setState(() {}));
      case 4:
        return Step5Confirmation(order: _order, onBack: _back, onSubmit: (orderNum) {
          setState(() { _orderNumber = orderNum; _step = 5; });
        });
      case 5:
        return Step6Thanks(orderNumber: _orderNumber);
      default:
        return const SizedBox();
    }
  }
}

// ─── Header / Progress ───────────────────────────────────────
class _Header extends StatelessWidget {
  final int step;
  const _Header({required this.step});

  @override
  Widget build(BuildContext context) {
    final steps = ['Produkt', 'Konfig', 'Email', 'Adress', 'Bekräfta'];
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 32, height: 32, decoration: BoxDecoration(color: const Color(0xFF185FA5), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.dashboard_rounded, color: Colors.white, size: 18)),
        const SizedBox(width: 10),
        const Text('PGP Order', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
      ]),
      const SizedBox(height: 24),
      if (step < 5) Row(
        children: List.generate(steps.length, (i) {
          final active = i == step;
          final done = i < step;
          return Expanded(child: Row(children: [
            Expanded(child: Column(children: [
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: done || active ? const Color(0xFF185FA5) : const Color(0xFFE0E0E0),
                  shape: BoxShape.circle,
                ),
                child: Center(child: done
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : Text('${i + 1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: active ? Colors.white : const Color(0xFF888888)))),
              ),
              const SizedBox(height: 4),
              Text(steps[i], style: TextStyle(fontSize: 11, color: active ? const Color(0xFF185FA5) : const Color(0xFF888888), fontWeight: active ? FontWeight.w500 : FontWeight.w400)),
            ])),
            if (i < steps.length - 1) Expanded(child: Container(height: 1, color: done ? const Color(0xFF185FA5) : const Color(0xFFE0E0E0), margin: const EdgeInsets.only(bottom: 20))),
          ]));
        }),
      ),
    ]);
  }
}

// ─── Step 1: Produktval ───────────────────────────────────────
class Step1ProductType extends StatelessWidget {
  final OrderState order;
  final Function(String) onNext;
  const Step1ProductType({super.key, required this.order, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Välj produkt', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
      const SizedBox(height: 4),
      const Text('Välj det alternativ som passar dig bäst.', style: TextStyle(fontSize: 13, color: Color(0xFF888888))),
      const SizedBox(height: 24),
      Row(children: [
        Expanded(child: _ProductCard(title: 'Endast terminal', description: 'Styr terminalen från din Android-mobil eller Android-platta.', icon: Icons.credit_card_outlined, onTap: () => onNext('terminal'))),
        const SizedBox(width: 16),
        Expanded(child: _ProductCard(title: 'Allt-i-ett', description: 'Kassan direkt på mobilen. Ingen annan hårdvara behövs.', icon: Icons.phone_android_outlined, onTap: () => onNext('allt_i_ett'))),
      ]),
    ]);
  }
}

class _ProductCard extends StatefulWidget {
  final String title, description;
  final IconData icon;
  final VoidCallback onTap;
  const _ProductCard({required this.title, required this.description, required this.icon, required this.onTap});
  @override
  State<_ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<_ProductCard> {
  bool _hovered = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _hovered ? const Color(0xFF185FA5) : const Color(0xFFE8E8E8), width: _hovered ? 2 : 1),
          ),
          child: Column(children: [
            Container(width: 56, height: 56, decoration: BoxDecoration(color: const Color(0xFFE8F0FA), borderRadius: BorderRadius.circular(12)), child: Icon(widget.icon, color: const Color(0xFF185FA5), size: 28)),
            const SizedBox(height: 16),
            Text(widget.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(widget.description, style: const TextStyle(fontSize: 13, color: Color(0xFF888888)), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: widget.onTap,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF185FA5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.symmetric(vertical: 10)),
              child: const Text('Välj'),
            )),
          ]),
        ),
      ),
    );
  }
}

// ─── Step 2: Konfigurera ──────────────────────────────────────
class Step2Configure extends StatelessWidget {
  final OrderState order;
  final VoidCallback onNext, onBack, onChanged;
  const Step2Configure({super.key, required this.order, required this.onNext, required this.onBack, required this.onChanged});

  static const List<String> _banks = ['Swedbank', 'SEB', 'Handelsbanken', 'Nordea', 'Danske Bank', 'ICA Banken', 'Annan'];

  @override
  Widget build(BuildContext context) {
    return _OrderCard(
      title: 'Konfigurera',
      description: 'Anpassa din beställning.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFF8F8F8), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFE8E8E8))),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Skattebox i molnet', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
              const SizedBox(height: 2),
              Text(order.skattebox ? '160 kr / mån' : 'Inte aktiverad', style: const TextStyle(fontSize: 12, color: Color(0xFF888888))),
            ])),
            Switch(value: order.skattebox, onChanged: (v) { order.skattebox = v; onChanged(); }, activeColor: const Color(0xFF185FA5)),
          ]),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFFE8F0FA), borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            _PriceRow(label: 'Terminal hyra (36 mån)', price: '${order.terminalPrice} kr / mån'),
            _PriceRow(label: 'Skattebox i molnet', price: '${order.skatteboxPrice} kr / mån'),
            const Divider(height: 20, color: Color(0xFFB8CDE8)),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Totalt', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
              Text('${order.total} kr / mån', style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15, color: Color(0xFF185FA5))),
            ]),
          ]),
        ),
        const SizedBox(height: 20),
        _fieldLabel('Vilken bank har du?'),
        const SizedBox(height: 5),
        DropdownButtonFormField<String>(
          value: order.bank,
          hint: const Text('Välj bank'),
          decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), filled: true, fillColor: Colors.white),
          items: _banks.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
          onChanged: (v) { order.bank = v; onChanged(); },
        ),
        const SizedBox(height: 24),
        _NavButtons(onBack: onBack, onNext: order.bank != null ? onNext : null),
      ]),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label, price;
  const _PriceRow({required this.label, required this.price});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF555555))),
      Text(price, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
    ]),
  );
}

// ─── Step 3: Email ────────────────────────────────────────────
class Step3Email extends StatefulWidget {
  final OrderState order;
  final VoidCallback onNext, onBack, onChanged;
  const Step3Email({super.key, required this.order, required this.onNext, required this.onBack, required this.onChanged});
  @override
  State<Step3Email> createState() => _Step3EmailState();
}

class _Step3EmailState extends State<Step3Email> {
  late final _emailCtrl = TextEditingController(text: widget.order.email);
  bool _loading = false;
  bool _found = false;
  String? _error;

  bool get _valid => _emailCtrl.text.contains('@') && _emailCtrl.text.contains('.');

  Future<void> _checkEmail() async {
    setState(() { _loading = true; _error = null; });
    try {
      widget.order.email = _emailCtrl.text.trim().toLowerCase();
      await widget.order.lookupCustomer(widget.order.email);
      if (mounted) {
        setState(() { _loading = false; _found = widget.order.existingUid != null; });
        widget.onNext();
      }
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = 'Kunde inte söka efter konto. Försök igen.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _OrderCard(
      title: 'Din e-postadress',
      description: 'Ange din e-post — vi kollar om du redan har ett konto.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _fieldLabel('E-postadress'),
        const SizedBox(height: 5),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(hintText: 'du@foretag.se'),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) { if (_valid) _checkEmail(); },
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(fontSize: 12, color: Color(0xFFA32D2D))),
        ],
        const SizedBox(height: 24),
        _NavButtons(
          onBack: widget.onBack,
          onNext: _valid && !_loading ? _checkEmail : null,
          nextLabel: _loading ? 'Söker...' : 'Nästa',
        ),
      ]),
    );
  }
}

// ─── Step 4: Adress ───────────────────────────────────────────
class Step4Address extends StatefulWidget {
  final OrderState order;
  final VoidCallback onNext, onBack, onChanged;
  const Step4Address({super.key, required this.order, required this.onNext, required this.onBack, required this.onChanged});
  @override
  State<Step4Address> createState() => _Step4AddressState();
}

class _Step4AddressState extends State<Step4Address> {
  late final _company = TextEditingController(text: widget.order.companyName);
  late final _org = TextEditingController(text: widget.order.orgNumber);
  late final _address = TextEditingController(text: widget.order.address);
  late final _postal = TextEditingController(text: widget.order.postalCode);
  late final _city = TextEditingController(text: widget.order.city);
  late final _delAddress = TextEditingController(text: widget.order.deliveryAddress);
  late final _delPostal = TextEditingController(text: widget.order.deliveryPostalCode);
  late final _delCity = TextEditingController(text: widget.order.deliveryCity);

  bool get _valid => _company.text.isNotEmpty && _org.text.isNotEmpty && _address.text.isNotEmpty && _postal.text.isNotEmpty && _city.text.isNotEmpty;

  void _save() {
    widget.order.companyName = _company.text.trim();
    widget.order.orgNumber = _org.text.trim();
    widget.order.address = _address.text.trim();
    widget.order.postalCode = _postal.text.trim();
    widget.order.city = _city.text.trim();
    widget.order.deliveryAddress = widget.order.sameAsAbove ? _address.text.trim() : _delAddress.text.trim();
    widget.order.deliveryPostalCode = widget.order.sameAsAbove ? _postal.text.trim() : _delPostal.text.trim();
    widget.order.deliveryCity = widget.order.sameAsAbove ? _city.text.trim() : _delCity.text.trim();
  }

  @override
  Widget build(BuildContext context) {
    return _OrderCard(
      title: 'Beställningsinformation',
      description: 'Fyll i dina uppgifter för faktura och leverans.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.order.existingUid != null) Container(
          padding: const EdgeInsets.all(10),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(color: const Color(0xFFE8F0FA), borderRadius: BorderRadius.circular(8)),
          child: const Row(children: [
            Icon(Icons.info_outline, size: 16, color: Color(0xFF185FA5)),
            SizedBox(width: 8),
            Expanded(child: Text('Dina uppgifter är hämtade från ditt befintliga konto.', style: TextStyle(fontSize: 12, color: Color(0xFF185FA5)))),
          ]),
        ),
        _sectionLabel('Företagsuppgifter'),
        const SizedBox(height: 12),
        _tf('Företagsnamn', _company),
        const SizedBox(height: 10),
        _tf('Organisationsnummer', _org, hint: '556677-8899'),
        const SizedBox(height: 20),
        _sectionLabel('Fakturadress'),
        const SizedBox(height: 12),
        _tf('Gatuadress', _address),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _tf('Postnummer', _postal)),
          const SizedBox(width: 10),
          Expanded(child: _tf('Stad', _city)),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Checkbox(value: widget.order.sameAsAbove, onChanged: (v) => setState(() { widget.order.sameAsAbove = v ?? true; widget.onChanged(); }), activeColor: const Color(0xFF185FA5)),
          const Text('Leveransadress samma som fakturadress', style: TextStyle(fontSize: 13)),
        ]),
        if (!widget.order.sameAsAbove) ...[
          const SizedBox(height: 12),
          _sectionLabel('Leveransadress'),
          const SizedBox(height: 12),
          _tf('Gatuadress', _delAddress),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _tf('Postnummer', _delPostal)),
            const SizedBox(width: 10),
            Expanded(child: _tf('Stad', _delCity)),
          ]),
        ],
        const SizedBox(height: 24),
        _NavButtons(onBack: widget.onBack, onNext: _valid ? () { _save(); widget.onNext(); } : null),
      ]),
    );
  }

  Widget _tf(String label, TextEditingController ctrl, {String? hint}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _fieldLabel(label), const SizedBox(height: 5),
      TextField(controller: ctrl, decoration: InputDecoration(hintText: hint ?? label), onChanged: (_) => setState(() {})),
    ],
  );

  Widget _sectionLabel(String text) => Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF185FA5)));
}

// ─── Step 5: Bekräfta ─────────────────────────────────────────
class Step5Confirmation extends StatefulWidget {
  final OrderState order;
  final VoidCallback onBack;
  final Function(String) onSubmit;
  const Step5Confirmation({super.key, required this.order, required this.onBack, required this.onSubmit});
  @override
  State<Step5Confirmation> createState() => _Step5ConfirmationState();
}

class _Step5ConfirmationState extends State<Step5Confirmation> {
  bool _submitting = false;

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      final orderNumber = await widget.order.saveOrder();
      widget.onSubmit(orderNumber);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Fel: ${e.toString()}'),
          backgroundColor: const Color(0xFFA32D2D),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ));
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return _OrderCard(
      title: 'Bekräfta beställning',
      description: 'Kontrollera din beställning innan du skickar.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _confirmRow('Produkt', o.productType == 'terminal' ? 'Endast terminal' : 'Allt-i-ett'),
        _confirmRow('Bank', o.bank ?? '-'),
        _confirmRow('Skattebox', o.skattebox ? 'Ja (160 kr/mån)' : 'Nej'),
        _confirmRow('Total kostnad', '${o.total} kr / mån'),
        const Divider(height: 24, color: Color(0xFFE8E8E8)),
        _confirmRow('E-post', o.email),
        _confirmRow('Företag', o.companyName),
        _confirmRow('Org.nummer', o.orgNumber),
        _confirmRow('Fakturadress', '${o.address}, ${o.postalCode} ${o.city}'),
        _confirmRow('Leveransadress', o.sameAsAbove ? 'Samma som fakturadress' : '${o.deliveryAddress}, ${o.deliveryPostalCode} ${o.deliveryCity}'),
        const SizedBox(height: 24),
        _NavButtons(
          onBack: widget.onBack,
          onNext: _submitting ? null : _submit,
          nextLabel: _submitting ? 'Skickar...' : 'Skicka beställning',
        ),
      ]),
    );
  }

  Widget _confirmRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 140, child: Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF888888)))),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
    ]),
  );
}

// ─── Step 6: Tack ─────────────────────────────────────────────
class Step6Thanks extends StatelessWidget {
  final String orderNumber;
  const Step6Thanks({super.key, required this.orderNumber});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(48),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE8E8E8))),
      child: Column(children: [
        Container(
          width: 72, height: 72,
          decoration: const BoxDecoration(color: Color(0xFFE6F4EA), shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, color: Color(0xFF2E7D32), size: 40),
        ),
        const SizedBox(height: 24),
        const Text('Tack för din beställning!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        const Text('Din terminal är på väg!', style: TextStyle(fontSize: 15, color: Color(0xFF888888))),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(color: const Color(0xFFF0F0F0), borderRadius: BorderRadius.circular(8)),
          child: Text('Ordernummer: $orderNumber', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF555555))),
        ),
        const SizedBox(height: 24),
        const Text('Vi skickar en orderbekräftelse till din e-post.\nHar du frågor? Kontakta oss på support@pgp.se', style: TextStyle(fontSize: 13, color: Color(0xFF888888)), textAlign: TextAlign.center),
        const SizedBox(height: 32),
        OutlinedButton(
          onPressed: () {},
          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF185FA5), side: const BorderSide(color: Color(0xFF185FA5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
          child: const Text('Logga in på självservering'),
        ),
      ]),
    );
  }
}

// ─── Shared ───────────────────────────────────────────────────
class _OrderCard extends StatelessWidget {
  final String title, description;
  final Widget child;
  const _OrderCard({required this.title, required this.description, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE8E8E8))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500)),
      const SizedBox(height: 4),
      Text(description, style: const TextStyle(fontSize: 13, color: Color(0xFF888888))),
      const SizedBox(height: 24),
      child,
    ]),
  );
}

class _NavButtons extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback? onNext;
  final String nextLabel;
  const _NavButtons({required this.onBack, this.onNext, this.nextLabel = 'Nästa'});
  @override
  Widget build(BuildContext context) => Row(children: [
    OutlinedButton(onPressed: onBack, style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF666666), side: const BorderSide(color: Color(0xFFDDDDDD)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)), child: const Text('Tillbaka')),
    const Spacer(),
    FilledButton(onPressed: onNext, style: FilledButton.styleFrom(backgroundColor: const Color(0xFF185FA5), disabledBackgroundColor: const Color(0xFFCCCCCC), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10)), child: Text(nextLabel)),
  ]);
}

Widget _fieldLabel(String text) => Text(text.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF888888), letterSpacing: 0.5));