import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/demo_catalog.dart';

/// Hardcoded ivory/burgundy tokens matching the design system
/// (#F8F5F0 background / #781F2A burgundy) so Slice B screens stay on-brand
/// even while the theme slice evolves in parallel.
abstract final class BColors {
  static const background = Color(0xFFF8F5F0);
  static const surface = Color(0xFFFFFEFC);
  static const burgundy = Color(0xFF781F2A);
  static const burgundyDark = Color(0xFF57151D);
  static const softAccent = Color(0xFFF0E5E2);
  static const chipFill = Color(0xFFF1EAE3);
  static const ink = Color(0xFF211D1B);
  static const muted = Color(0xFF817873);
  static const border = Color(0xFFE9E1D9);
  static const warning = Color(0xFF9A6206);
  static const warningSoft = Color(0xFFFFF3D6);
  static const success = Color(0xFF1E7A5A);
  static const successSoft = Color(0xFFE6F2EC);
  static const star = Color(0xFFF2A93B);
}

String formatPkr(num amount) {
  final s = amount.round().abs().toString();
  final buf = StringBuffer(amount < 0 ? '-Rs ' : 'Rs ');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}

/// Small status badge (e.g. "ON THIS DEVICE", "UNCLAIMED").
class StatusBadge extends StatelessWidget {
  final String label;
  const StatusBadge({super.key, this.label = 'STATUS'});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: BColors.burgundy,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.7,
      ),
    ),
  );
}

/// Honest status banner (availability, on-device records, etc.).
class StatusBanner extends StatelessWidget {
  final String text;
  const StatusBanner({super.key, required this.text});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: BColors.warningSoft,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: BColors.warning.withValues(alpha: 0.4)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded, color: BColors.warning),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StatusBadge(label: 'NOTE'),
              const SizedBox(height: 6),
              Text(
                text,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: BColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Back-compat aliases; new code uses [StatusBadge] / [StatusBanner].
typedef SampleBadge = StatusBadge;
typedef SampleBanner = StatusBanner;

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
    child: Column(
      children: [
        Icon(icon, size: 48, color: BColors.muted),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: BColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: BColors.muted),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
        ],
      ],
    ),
  );
}

/// Selectable pill used for species/category/slot filters.
class FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: BColors.burgundy,
      backgroundColor: BColors.chipFill,
      side: const BorderSide(color: BColors.border),
      labelStyle: TextStyle(
        color: selected ? Colors.white : BColors.ink,
        fontWeight: FontWeight.w700,
      ),
      showCheckmark: false,
    ),
  );
}

/// Persisted local state: discover favourites, adoption
/// inquiries, cart, wishlist and local (guest / offline) orders.
/// Stored in SharedPreferences; signed-in orders also go to Firestore.
class LocalStore {
  LocalStore._();

  /// Bump to rebuild listeners after any mutation.
  static final ValueNotifier<int> version = ValueNotifier<int>(0);

  static bool _loaded = false;
  static Future<void>? _loading;

  static final Set<String> discoverFavourites = {};
  static final Set<String> inquiries = {};
  static final Set<String> wishlist = {};

  /// productId -> quantity
  static final Map<String, int> cart = {};

  /// Firestore catalog products loaded this session, so cart rows and
  /// totals use live catalog data when it has been seeded.
  static final Map<String, DemoProduct> productOverrides = {};

  static DemoProduct? productById(String id) =>
      productOverrides[id] ?? demoProductById(id);

  /// Local order records (newest first), JSON-safe maps.
  static final List<Map<String, dynamic>> localOrders = [];

  /// Local appointment requests (guest bookings / offline cache).
  static final List<Map<String, dynamic>> localAppointments = [];

  static const _kFav = 'slice_b_discover_favourites';
  static const _kInquiries = 'slice_b_adoption_inquiries';
  static const _kWishlist = 'slice_b_wishlist';
  static const _kCart = 'slice_b_cart';
  static const _kOrders = 'slice_b_local_orders';
  static const _kAppointments = 'slice_b_local_appointments';

  static Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loading ??= _load();
  }

  static Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      discoverFavourites
        ..clear()
        ..addAll(prefs.getStringList(_kFav) ?? const []);
      inquiries
        ..clear()
        ..addAll(prefs.getStringList(_kInquiries) ?? const []);
      wishlist
        ..clear()
        ..addAll(prefs.getStringList(_kWishlist) ?? const []);
      cart.clear();
      final rawCart = prefs.getString(_kCart);
      if (rawCart != null) {
        final decoded = jsonDecode(rawCart);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (v is num && v > 0) {
              cart['$k'] = v.toInt();
            }
          });
        }
      }
      localOrders.clear();
      final rawOrders = prefs.getString(_kOrders);
      if (rawOrders != null) {
        final decoded = jsonDecode(rawOrders);
        if (decoded is List) {
          for (final o in decoded) {
            if (o is Map) {
              localOrders.add(Map<String, dynamic>.from(o));
            }
          }
        }
      }
      localAppointments.clear();
      final rawAppts = prefs.getString(_kAppointments);
      if (rawAppts != null) {
        final decoded = jsonDecode(rawAppts);
        if (decoded is List) {
          for (final a in decoded) {
            if (a is Map) {
              localAppointments.add(Map<String, dynamic>.from(a));
            }
          }
        }
      }
    } catch (_) {
      // Persistence unavailable (e.g. tests) — in-memory state still works.
    }
    _loaded = true;
    _loading = null;
    version.value++;
  }

  static Future<void> _persist() async {
    version.value++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kFav, discoverFavourites.toList());
      await prefs.setStringList(_kInquiries, inquiries.toList());
      await prefs.setStringList(_kWishlist, wishlist.toList());
      await prefs.setString(_kCart, jsonEncode(cart));
      await prefs.setString(_kOrders, jsonEncode(localOrders));
      await prefs.setString(_kAppointments, jsonEncode(localAppointments));
    } catch (_) {
      // See _load: in-memory fallback.
    }
  }

  static Future<void> toggleDiscoverFavourite(String petId) async {
    await ensureLoaded();
    discoverFavourites.contains(petId)
        ? discoverFavourites.remove(petId)
        : discoverFavourites.add(petId);
    await _persist();
  }

  static Future<void> recordInquiry(String petId) async {
    await ensureLoaded();
    inquiries.add(petId);
    await _persist();
  }

  static Future<void> toggleWishlist(String productId) async {
    await ensureLoaded();
    wishlist.contains(productId)
        ? wishlist.remove(productId)
        : wishlist.add(productId);
    await _persist();
  }

  static int get cartCount => cart.values.fold(0, (a, b) => a + b);

  static int get cartSubtotalPkr {
    var total = 0;
    cart.forEach((id, qty) {
      final p = productById(id);
      if (p != null) total += p.pricePkr * qty;
    });
    return total;
  }

  static Future<void> setCartQty(String productId, int qty) async {
    await ensureLoaded();
    if (qty <= 0) {
      cart.remove(productId);
    } else {
      cart[productId] = qty.clamp(1, 99);
    }
    await _persist();
  }

  static Future<void> addToCart(String productId, {int qty = 1}) =>
      setCartQty(productId, (cart[productId] ?? 0) + qty);

  static Future<void> clearCart() async {
    cart.clear();
    await _persist();
  }

  static Future<void> addLocalOrder(Map<String, dynamic> order) async {
    await ensureLoaded();
    localOrders.insert(0, order);
    await _persist();
  }

  static Future<void> addLocalAppointment(
    Map<String, dynamic> appointment,
  ) async {
    await ensureLoaded();
    localAppointments.insert(0, appointment);
    await _persist();
  }

  static Future<void> updateLocalAppointmentStatus(
    String id,
    String status,
  ) async {
    await ensureLoaded();
    for (final a in localAppointments) {
      if (a['id'] == id) a['status'] = status;
    }
    await _persist();
  }
}
