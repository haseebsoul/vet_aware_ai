import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_catalog.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';

const int kDeliveryFeePkr = 250;
const int kFreeDeliveryThresholdPkr = 5000;

int deliveryFeeFor(int subtotal) =>
    subtotal == 0 || subtotal >= kFreeDeliveryThresholdPkr
    ? 0
    : kDeliveryFeePkr;

/// Cart (persisted in SharedPreferences) over the store catalog.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    LocalStore.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BColors.background,
      appBar: AppBar(
        backgroundColor: BColors.background,
        title: const Text('Cart'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          IconButton(
            tooltip: 'Order history',
            icon: const Icon(Icons.receipt_long_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const OrderHistoryScreen(),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: LocalStore.version,
          builder: (context, _, _) {
            final entries = LocalStore.cart.entries
                .map((e) => (LocalStore.productById(e.key), e.value))
                .where((e) => e.$1 != null)
                .map((e) => (e.$1!, e.$2))
                .toList();
            if (entries.isEmpty) {
              return EmptyState(
                icon: Icons.shopping_cart_outlined,
                title: 'Your cart is empty',
                message: 'Add products from the store catalog to check out.',
                actionLabel: 'Back to store',
                onAction: () => Navigator.maybePop(context),
              );
            }
            final subtotal = LocalStore.cartSubtotalPkr;
            final delivery = deliveryFeeFor(subtotal);
            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    children: [
                      const StatusBanner(
                        text:
                            'Catalog order — availability and delivery '
                            'are confirmed after you place the order. '
                            'Payment is cash on delivery.',
                      ),
                      const SizedBox(height: 16),
                      for (final (p, qty) in entries) ...[
                        _CartRow(product: p, qty: qty),
                        const SizedBox(height: 12),
                      ],
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Clear cart?'),
                                content: const Text(
                                  'Remove all items from your cart?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Keep'),
                                  ),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: BColors.burgundy,
                                    ),
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Clear'),
                                  ),
                                ],
                              ),
                            );
                            if (ok == true) await LocalStore.clearCart();
                          },
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Clear cart'),
                        ),
                      ),
                    ],
                  ),
                ),
                _SummaryBar(
                  subtotal: subtotal,
                  delivery: delivery,
                  buttonLabel: 'Checkout',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CheckoutScreen(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  final DemoProduct product;
  final int qty;
  const _CartRow({required this.product, required this.qty});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              product.imagePath,
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 72,
                height: 72,
                color: BColors.softAccent,
                child: const Icon(
                  Icons.shopping_bag_rounded,
                  color: BColors.burgundy,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: BColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatPkr(product.pricePkr)} each · ${product.category}',
                  style: const TextStyle(color: BColors.muted, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: qty == 1 ? 'Remove item' : 'Decrease',
                      visualDensity: VisualDensity.compact,
                      onPressed: () =>
                          LocalStore.setCartQty(product.id, qty - 1),
                      icon: Icon(
                        qty == 1
                            ? Icons.delete_outline_rounded
                            : Icons.remove_rounded,
                        size: 18,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '$qty',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Increase',
                      visualDensity: VisualDensity.compact,
                      onPressed: qty < 99
                          ? () => LocalStore.setCartQty(product.id, qty + 1)
                          : null,
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                    const Spacer(),
                    Text(
                      formatPkr(product.pricePkr * qty),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: BColors.burgundyDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBar extends StatelessWidget {
  final int subtotal;
  final int delivery;
  final String buttonLabel;
  final VoidCallback? onPressed;
  const _SummaryBar({
    required this.subtotal,
    required this.delivery,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
    decoration: const BoxDecoration(
      color: BColors.surface,
      border: Border(top: BorderSide(color: BColors.border)),
    ),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _line('Subtotal', formatPkr(subtotal)),
          _line('Delivery', delivery == 0 ? 'Free' : formatPkr(delivery)),
          const Divider(height: 20),
          _line('Total', formatPkr(subtotal + delivery), bold: true),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: BColors.burgundy,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: onPressed,
              child: Text(buttonLabel),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _line(String k, String v, {bool bold = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            k,
            style: TextStyle(
              color: bold ? BColors.ink : BColors.muted,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          v,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: bold ? BColors.burgundyDark : BColors.ink,
          ),
        ),
      ],
    ),
  );
}

/// Checkout: cash on delivery (online payment is not available yet
/// and is shown as such). Signed-in orders save to Firestore
/// `users/{uid}/orders`; guests keep the order on-device. The
/// internal `isSandbox`/`sandbox-placed` fields remain because
/// firestore.rules only accept client orders in that state — payment
/// and fulfilment state are server/admin controlled.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  String _payment = 'Cash on delivery';
  bool _placing = false;

  static const _payments = [
    'Cash on delivery',
    'Card / JazzCash / Easypaisa (coming soon)',
  ];

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (!_form.currentState!.validate()) return;
    if (LocalStore.cart.isEmpty) return;
    setState(() => _placing = true);
    final subtotal = LocalStore.cartSubtotalPkr;
    final delivery = deliveryFeeFor(subtotal);
    final now = DateTime.now();
    final orderId = 'order-${now.millisecondsSinceEpoch.toRadixString(36)}';
    final items = LocalStore.cart.entries
        .map((e) {
          final p = LocalStore.productById(e.key);
          if (p == null) return null;
          return {
            'productId': p.id,
            'name': p.name,
            'qty': e.value,
            'pricePkr': p.pricePkr,
            'isSample': p.isSample,
          };
        })
        .whereType<Map<String, dynamic>>()
        .toList();
    final order = <String, dynamic>{
      'id': orderId,
      'items': items,
      'subtotalPkr': subtotal,
      'deliveryPkr': delivery,
      'totalPkr': subtotal + delivery,
      'paymentMethod': _payment,
      'isSandbox': true,
      'status': 'sandbox-placed',
      'customerName': _name.text.trim(),
      'phone': _phone.text.trim(),
      'address': _address.text.trim(),
      'city': _city.text.trim(),
      'createdAtIso': now.toUtc().toIso8601String(),
    };

    var savedWhere = 'on this device';
    final uid = FirebaseAuthService.uid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('orders')
            .doc(orderId)
            .set({...order, 'createdAt': FieldValue.serverTimestamp()});
        savedWhere = 'to your account';
      } catch (_) {
        savedWhere = 'on this device (cloud save failed)';
      }
    }
    // Local copy always, so history works offline / as guest.
    await LocalStore.addLocalOrder(order);
    await LocalStore.clearCart();
    if (!mounted) return;
    setState(() => _placing = false);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_rounded,
          color: BColors.success,
          size: 44,
        ),
        title: const Text('Order placed'),
        content: Text(
          'Order $orderId · ${formatPkr(subtotal + delivery)}\n\n'
          'Saved $savedWhere. '
          '${savedWhere == 'to your account' ? 'Availability and delivery will be confirmed with you; please keep cash ready on delivery.' : 'It has not been sent yet — sign in and place the order again so it can be confirmed and delivered.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => const OrderHistoryScreen(),
                ),
              );
            },
            child: const Text('View orders'),
          ),
        ],
      ),
    );
    if (mounted) Navigator.maybePop(context);
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: BColors.surface,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: BColors.border),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final subtotal = LocalStore.cartSubtotalPkr;
    final delivery = deliveryFeeFor(subtotal);
    return Scaffold(
      backgroundColor: BColors.background,
      appBar: AppBar(
        backgroundColor: BColors.background,
        title: const Text('Checkout'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: subtotal == 0
            ? EmptyState(
                icon: Icons.shopping_cart_outlined,
                title: 'Nothing to check out',
                message: 'Your cart is empty.',
                actionLabel: 'Back',
                onAction: () => Navigator.maybePop(context),
              )
            : Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
                  children: [
                    const StatusBanner(
                      text:
                          'Cash on delivery. Online payment is not '
                          'available yet — never enter card details '
                          'in VetAware.',
                    ),
                    const SizedBox(height: 20),
                    const _Heading('Delivery details'),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _name,
                      decoration: _dec('Full name', Icons.person_rounded),
                      validator: (v) => (v == null || v.trim().length < 2)
                          ? 'Enter your name'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: _dec('Phone', Icons.phone_rounded),
                      validator: (v) =>
                          (v == null ||
                              v.replaceAll(RegExp(r'\D'), '').length < 10)
                          ? 'Enter a valid phone number'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _address,
                      decoration: _dec('Address', Icons.home_rounded),
                      validator: (v) => (v == null || v.trim().length < 6)
                          ? 'Enter your address'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _city,
                      decoration: _dec('City', Icons.location_city_rounded),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter your city'
                          : null,
                    ),
                    const SizedBox(height: 24),
                    const _Heading('Payment'),
                    const SizedBox(height: 8),
                    RadioGroup<String>(
                      groupValue: _payment,
                      onChanged: (v) =>
                          setState(() => _payment = v ?? _payment),
                      child: Column(
                        children: [
                          for (final m in _payments)
                            RadioListTile<String>(
                              value: m,
                              enabled: m == 'Cash on delivery',
                              activeColor: BColors.burgundy,
                              contentPadding: EdgeInsets.zero,
                              title: Text(m),
                              subtitle: Text(
                                m == 'Cash on delivery'
                                    ? 'Pay when your order arrives'
                                    : 'Not available yet',
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: BColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: BColors.border),
                      ),
                      child: Column(
                        children: [
                          _totalLine('Subtotal', formatPkr(subtotal)),
                          _totalLine(
                            'Delivery',
                            delivery == 0 ? 'Free' : formatPkr(delivery),
                          ),
                          const Divider(height: 20),
                          _totalLine(
                            'Total',
                            formatPkr(subtotal + delivery),
                            bold: true,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            FirebaseAuthService.isSignedIn
                                ? 'Order will be saved to your account.'
                                : 'You are checking out as a guest — the '
                                      'order will be saved on this device.',
                            style: const TextStyle(color: BColors.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: BColors.burgundy,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _placing ? null : _placeOrder,
                      icon: const Icon(Icons.lock_rounded),
                      label: Text(
                        _placing
                            ? 'Placing order…'
                            : 'Place order · '
                                  '${formatPkr(subtotal + delivery)}',
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _totalLine(String k, String v, {bool bold = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            k,
            style: TextStyle(
              color: bold ? BColors.ink : BColors.muted,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      color: BColors.ink,
    ),
  );
}

/// Order history: Firestore `users/{uid}/orders` when signed in,
/// merged with on-device orders (deduplicated by id).
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});
  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  @override
  void initState() {
    super.initState();
    LocalStore.ensureLoaded();
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuthService.uid;
    return Scaffold(
      backgroundColor: BColors.background,
      appBar: AppBar(
        backgroundColor: BColors.background,
        title: const Text('Order history'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<int>(
          valueListenable: LocalStore.version,
          builder: (context, _, _) {
            if (uid == null) {
              return _list(LocalStore.localOrders, guest: true);
            }
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('orders')
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting &&
                    LocalStore.localOrders.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(color: BColors.burgundy),
                  );
                }
                final merged = <String, Map<String, dynamic>>{};
                for (final o in LocalStore.localOrders) {
                  merged['${o['id']}'] = o;
                }
                if (snap.hasData) {
                  for (final d in snap.data!.docs) {
                    merged[d.id] = {...d.data(), 'id': d.id};
                  }
                }
                final orders = merged.values.toList()
                  ..sort(
                    (a, b) => '${b['createdAtIso'] ?? ''}'.compareTo(
                      '${a['createdAtIso'] ?? ''}',
                    ),
                  );
                return _list(
                  orders,
                  cloudError: snap.hasError
                      ? 'Could not load cloud orders — showing orders '
                            'saved on this device.'
                      : null,
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _list(
    List<Map<String, dynamic>> orders, {
    bool guest = false,
    String? cloudError,
  }) {
    if (orders.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_rounded,
        title: 'No orders yet',
        message: guest
            ? 'Orders you place as a guest will appear here '
                  '(saved on this device).'
            : 'Orders you place will appear here.',
        actionLabel: 'Back',
        onAction: () => Navigator.maybePop(context),
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
      children: [
        if (cloudError != null) ...[
          StatusBanner(text: cloudError),
          const SizedBox(height: 14),
        ],
        for (final o in orders) ...[
          _OrderCard(order: o),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final items = (order['items'] as List?) ?? const [];
    final date = DateTime.tryParse('${order['createdAtIso'] ?? ''}');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: BColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: BColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order['id'] ?? 'order'}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const StatusBadge(label: 'AWAITING CONFIRMATION'),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (date != null)
                '${date.day}/${date.month}/${date.year} '
                    '${date.hour.toString().padLeft(2, '0')}:'
                    '${date.minute.toString().padLeft(2, '0')}',
              order['status'] == 'sandbox-placed'
                  ? 'placed'
                  : '${order['status'] ?? ''}',
              '${order['paymentMethod'] ?? ''}',
            ].where((s) => s.isNotEmpty).join(' · '),
            style: const TextStyle(color: BColors.muted, fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          for (final raw in items)
            if (raw is Map)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Expanded(child: Text('${raw['name']} × ${raw['qty']}')),
                    Text(
                      formatPkr(
                        ((raw['pricePkr'] as num?) ?? 0) *
                            ((raw['qty'] as num?) ?? 1),
                      ),
                    ),
                  ],
                ),
              ),
          const Divider(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                formatPkr((order['totalPkr'] as num?) ?? 0),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: BColors.burgundyDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
