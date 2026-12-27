import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/demo_catalog.dart';
import 'firebase_auth_service.dart';

/// Pastel reference tokens matching the design system (pastel family in
/// `VetPalette`: #F4F3F0 ground, lavender/mint/yellow/blue cards,
/// charcoal pill actions) so Slice B screens stay on-brand even while
/// the theme slice evolves in parallel. Legacy names are kept:
/// [burgundy] is now the charcoal primary-action colour and
/// [burgundyDark] its pressed/darker variant.
abstract final class BColors {
  static const background = Color(0xFFF4F3F0);
  static const surface = Color(0xFFFFFFFF);
  static const burgundy = Color(0xFF202124); // charcoal primary action
  static const burgundyDark = Color(0xFF17181A);
  static const softAccent = Color(0xFFDCD1ED); // pastel lavender
  static const chipFill = Color(0xFFECE9E4);
  static const ink = Color(0xFF202124);
  static const muted = Color(0xFF76716C);
  static const border = Color(0xFFE3E0DB);
  static const warning = Color(0xFF8A6100);
  static const warningSoft = Color(0xFFFDF3D0); // pastel yellow tint
  static const success = Color(0xFF1E7A5A);
  static const successSoft = Color(0xFFC8DFDC); // pastel mint
  static const star = Color(0xFFF2A93B);
  // Pastel family, for badges/cards that want the raw reference hues.
  static const pastelLavender = Color(0xFFDCD1ED);
  static const pastelMint = Color(0xFFC8DFDC);
  static const pastelYellow = Color(0xFFF8E5A5);
  static const pastelBlue = Color(0xFFB9C6E3);
  static const charcoal = Color(0xFF202124);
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
      color: BColors.pastelLavender,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: BColors.charcoal,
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

/// Persisted local state: discover favourites, adoption inquiries,
/// cart, wishlist, local (guest / offline) orders and local
/// appointments. Stored in SharedPreferences; signed-in orders and
/// appointments also go to Firestore.
///
/// Isolation: every collection is namespaced by Firebase UID
/// (`<legacyKey>::<uid>`, or `<legacyKey>::guest` when signed out), so one
/// account can never read another account's on-device cart, orders or
/// appointments. Switching accounts (or logging out) clears the
/// in-memory copies immediately; the previous account's records stay
/// stored under its own UID and reappear when it signs back in.
///
/// Migration: records written by older versions under the unscoped
/// legacy keys are preserved. The first signed-in account to load
/// claims unowned legacy records (cart, favourites, wishlist,
/// inquiries, and orders/appointments with no owner or a guest owner)
/// into its namespace and the legacy copy is removed. Legacy
/// orders/appointments that carry another account's `ownerUid` are
/// left in place for that account to claim, never shown to anyone
/// else. A guest session never claims legacy records.
class LocalStore {
  LocalStore._();

  /// Bump to rebuild listeners after any mutation.
  static final ValueNotifier<int> version = ValueNotifier<int>(0);

  static const _guestScope = 'guest';

  static bool _loaded = false;
  static Future<void>? _loading;
  static String? _loadingScope;

  /// UID (or [_guestScope]) whose namespace is currently in memory.
  /// Null before the first load and after [clearSessionLocalState].
  static String? _activeScope;

  /// Incremented on every account switch / session clear so a load or
  /// persist started for the previous account cannot repopulate or
  /// overwrite the new account's state.
  static int _generation = 0;

  /// Test-only override for the signed-in UID, so tests can simulate
  /// two accounts without Firebase. Null in production, where the UID
  /// comes from [FirebaseAuthService].
  @visibleForTesting
  static String? Function()? debugUidResolver;

  /// UID whose data is currently in memory, or null for guest/none.
  static String? get activeUid =>
      (_activeScope == null || _activeScope == _guestScope)
      ? null
      : _activeScope;

  @visibleForTesting
  static String? get debugActiveScope => _activeScope;

  static final Set<String> discoverFavourites = {};
  static final Set<String> inquiries = {};
  static final Set<String> wishlist = {};

  /// productId -> quantity
  static final Map<String, int> cart = {};

  /// Firestore catalog products loaded this session, so cart rows and
  /// totals use live catalog data when it has been seeded. Catalog
  /// data is not per-account, so this is deliberately not namespaced
  /// or cleared on logout.
  static final Map<String, DemoProduct> productOverrides = {};

  static DemoProduct? productById(String id) =>
      productOverrides[id] ?? demoProductById(id);

  /// Local order records (newest first), JSON-safe maps.
  static final List<Map<String, dynamic>> localOrders = [];

  /// Local appointment requests (guest bookings / offline cache).
  static final List<Map<String, dynamic>> localAppointments = [];

  // Legacy unscoped keys (pre-isolation). Only read for migration;
  // never written again except to leave another owner's records in
  // place for that owner to claim.
  static const _kFav = 'slice_b_discover_favourites';
  static const _kInquiries = 'slice_b_adoption_inquiries';
  static const _kWishlist = 'slice_b_wishlist';
  static const _kCart = 'slice_b_cart';
  static const _kOrders = 'slice_b_local_orders';
  static const _kAppointments = 'slice_b_local_appointments';

  static String _scopeForUid(String? uid) {
    final trimmed = uid?.trim();
    return (trimmed == null || trimmed.isEmpty) ? _guestScope : trimmed;
  }

  static String get _resolvedScope => _scopeForUid(
    debugUidResolver != null ? debugUidResolver!() : FirebaseAuthService.uid,
  );

  static String _key(String base, String scope) =>
      '$base::${Uri.encodeComponent(scope)}';

  /// Load the current account's namespace. If the signed-in UID has
  /// changed since the last load (account switch without an explicit
  /// [loadForUser]/[clearSessionLocalState]), the previous account's
  /// in-memory data is dropped synchronously and the new account's
  /// namespace is loaded instead.
  static Future<void> ensureLoaded() {
    final scope = _resolvedScope;
    if (_loaded && _activeScope == scope) return Future.value();
    if (_loading != null && _loadingScope == scope) return _loading!;
    return _startLoad(scope);
  }

  /// Load [uid]'s namespace (null = guest). Called after sign-in /
  /// sign-up and at startup once Firebase has restored the session.
  static Future<void> loadForUser(String? uid) {
    final scope = _scopeForUid(uid);
    if (_loaded && _activeScope == scope) return Future.value();
    if (_loading != null && _loadingScope == scope) return _loading!;
    return _startLoad(scope);
  }

  static Future<void> _startLoad(String scope) {
    final generation = ++_generation;
    // Drop the previous account's data before any await, so it is
    // never visible to the next account even while loading.
    _clearInMemory();
    _loaded = false;
    _activeScope = scope;
    _loadingScope = scope;
    final future = _load(scope, generation);
    _loading = future;
    return future;
  }

  /// Logout / account deletion: drop every in-memory copy of the
  /// account's local data. Persisted records stay under that UID's
  /// namespace and are restored if the same account signs back in.
  static void clearSessionLocalState() {
    _generation++;
    _clearInMemory();
    _loaded = false;
    _activeScope = null;
    _loading = null;
    _loadingScope = null;
    version.value++;
  }

  static void _clearInMemory() {
    discoverFavourites.clear();
    inquiries.clear();
    wishlist.clear();
    cart.clear();
    localOrders.clear();
    localAppointments.clear();
  }

  static Future<void> _load(String scope, int generation) async {
    var fav = <String>{};
    var inq = <String>{};
    var wish = <String>{};
    var loadedCart = <String, int>{};
    var orders = <Map<String, dynamic>>[];
    var appointments = <Map<String, dynamic>>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      if (generation != _generation) return; // superseded / logged out
      try {
        await _relocateForeignRecords(prefs, scope);
        if (scope != _guestScope) await _migrateLegacy(prefs, scope);
      } catch (_) {
        // Migration must never block loading; legacy records stay
        // untouched and migration is retried on the next load.
      }
      if (generation != _generation) return;
      fav = (prefs.getStringList(_key(_kFav, scope)) ?? const []).toSet();
      inq = (prefs.getStringList(_key(_kInquiries, scope)) ?? const []).toSet();
      wish = (prefs.getStringList(_key(_kWishlist, scope)) ?? const []).toSet();
      loadedCart = _decodeCart(prefs.getString(_key(_kCart, scope)));
      orders = _visibleRecords(
        _decodeRecords(prefs.getString(_key(_kOrders, scope))),
        scope,
      );
      appointments = _visibleRecords(
        _decodeRecords(prefs.getString(_key(_kAppointments, scope))),
        scope,
      );
    } catch (_) {
      // Persistence unavailable (e.g. tests) — in-memory state (empty
      // for this account) still works.
    }
    if (generation != _generation) return;
    discoverFavourites
      ..clear()
      ..addAll(fav);
    inquiries
      ..clear()
      ..addAll(inq);
    wishlist
      ..clear()
      ..addAll(wish);
    cart
      ..clear()
      ..addAll(loadedCart);
    localOrders
      ..clear()
      ..addAll(orders);
    localAppointments
      ..clear()
      ..addAll(appointments);
    _loaded = true;
    _loading = null;
    _loadingScope = null;
    version.value++;
  }

  static Map<String, int> _decodeCart(String? raw) {
    final result = <String, int>{};
    if (raw == null) return result;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        decoded.forEach((k, v) {
          if (v is num && v > 0) result['$k'] = v.toInt();
        });
      }
    } catch (_) {
      // Corrupt value: treat as empty rather than crashing; the raw
      // value is left in place until the next persist for this scope.
    }
    return result;
  }

  /// Null when [raw] is absent or undecodable (callers preserving
  /// records must not delete what they could not parse).
  static List<Map<String, dynamic>>? _decodeRecords(String? raw) {
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return [
        for (final entry in decoded)
          if (entry is Map) Map<String, dynamic>.from(entry),
      ];
    } catch (_) {
      return null;
    }
  }

  static String? _recordOwner(Map<String, dynamic> record) {
    final owner = record['ownerUid'] ?? record['uid'];
    final trimmed = owner?.toString().trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  /// Records [scope] may see: its own, plus unowned/guest records
  /// already inside its namespace. Another UID's records are hidden
  /// here and relocated to that UID by [_relocateForeignRecords].
  static List<Map<String, dynamic>> _visibleRecords(
    List<Map<String, dynamic>>? records,
    String scope,
  ) {
    if (records == null) return [];
    return [
      for (final record in records)
        if (_recordOwner(record) == null ||
            _recordOwner(record) == _guestScope ||
            _recordOwner(record) == scope)
          record,
    ];
  }

  static List<Map<String, dynamic>> _mergeById(
    List<Map<String, dynamic>> primary,
    List<Map<String, dynamic>> extra,
  ) {
    final seen = {for (final r in primary) '${r['id']}'};
    return [
      ...primary,
      for (final r in extra)
        if (!seen.contains('${r['id']}')) r,
    ];
  }

  /// Move any other account's records that somehow ended up in this
  /// namespace (e.g. written before isolation existed) into that
  /// account's namespace, preserving them instead of showing or
  /// deleting them.
  static Future<void> _relocateForeignRecords(
    SharedPreferences prefs,
    String scope,
  ) async {
    for (final base in [_kOrders, _kAppointments]) {
      final records = _decodeRecords(prefs.getString(_key(base, scope)));
      if (records == null) continue;
      final foreign = <String, List<Map<String, dynamic>>>{};
      final mine = <Map<String, dynamic>>[];
      for (final record in records) {
        final owner = _recordOwner(record);
        if (owner == null || owner == _guestScope || owner == scope) {
          mine.add(record);
        } else {
          foreign.putIfAbsent(owner, () => []).add(record);
        }
      }
      if (foreign.isEmpty) continue;
      for (final entry in foreign.entries) {
        final ownerKey = _key(base, entry.key);
        final existing = _decodeRecords(prefs.getString(ownerKey)) ?? [];
        await prefs.setString(
          ownerKey,
          jsonEncode(_mergeById(existing, entry.value)),
        );
      }
      await prefs.setString(_key(base, scope), jsonEncode(mine));
    }
  }

  /// Claim pre-isolation legacy records into [scope]'s namespace.
  /// See the class doc for exactly what is claimed and what is left
  /// for its owner.
  static Future<void> _migrateLegacy(
    SharedPreferences prefs,
    String scope,
  ) async {
    // Whole-collection values with no per-record owner: claim only
    // when this account has no namespaced value yet, so migration
    // can never overwrite newer data.
    for (final base in [_kFav, _kInquiries, _kWishlist]) {
      if (prefs.containsKey(_key(base, scope))) continue;
      final legacy = prefs.getStringList(base);
      if (legacy == null) continue;
      await prefs.setStringList(_key(base, scope), legacy);
      await prefs.remove(base);
    }
    if (!prefs.containsKey(_key(_kCart, scope))) {
      final legacyCart = prefs.getString(_kCart);
      if (legacyCart != null) {
        await prefs.setString(_key(_kCart, scope), legacyCart);
        await prefs.remove(_kCart);
      }
    }
    // Orders/appointments: claim this account's and unowned/guest
    // records; leave another account's records under the legacy key
    // for that account to claim when it signs in.
    for (final base in [_kOrders, _kAppointments]) {
      final legacy = _decodeRecords(prefs.getString(base));
      if (legacy == null || legacy.isEmpty) continue;
      final mine = <Map<String, dynamic>>[];
      final theirs = <Map<String, dynamic>>[];
      for (final record in legacy) {
        final owner = _recordOwner(record);
        if (owner == null || owner == _guestScope || owner == scope) {
          mine.add(record);
        } else {
          theirs.add(record);
        }
      }
      if (mine.isEmpty) continue;
      final namespacedKey = _key(base, scope);
      final existing = _decodeRecords(prefs.getString(namespacedKey)) ?? [];
      await prefs.setString(
        namespacedKey,
        jsonEncode(_mergeById(existing, mine)),
      );
      if (theirs.isEmpty) {
        await prefs.remove(base);
      } else {
        await prefs.setString(base, jsonEncode(theirs));
      }
    }
  }

  static Future<void> _persist() async {
    version.value++;
    final scope = _activeScope;
    // No active account (e.g. just logged out): never write the
    // cleared in-memory state over anyone's stored records.
    if (scope == null) return;
    final generation = _generation;
    // Snapshot synchronously, before any await, so a later account
    // switch cannot leak this account's data into its namespace or
    // vice versa.
    final fav = discoverFavourites.toList();
    final inq = inquiries.toList();
    final wish = wishlist.toList();
    final cartJson = jsonEncode(cart);
    final ordersJson = jsonEncode(localOrders);
    final appointmentsJson = jsonEncode(localAppointments);
    try {
      final prefs = await SharedPreferences.getInstance();
      // Superseded by a switch/clear before the write landed; the
      // newer session owns persistence now.
      if (generation != _generation) return;
      await prefs.setStringList(_key(_kFav, scope), fav);
      await prefs.setStringList(_key(_kInquiries, scope), inq);
      await prefs.setStringList(_key(_kWishlist, scope), wish);
      await prefs.setString(_key(_kCart, scope), cartJson);
      await prefs.setString(_key(_kOrders, scope), ordersJson);
      await prefs.setString(_key(_kAppointments, scope), appointmentsJson);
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

  static Future<void> addToCart(String productId, {int qty = 1}) async {
    // Load first: reading the cart before this account's namespace
    // is loaded would use the previous account's (or empty) cart
    // and then persist over this account's stored records.
    await ensureLoaded();
    await setCartQty(productId, (cart[productId] ?? 0) + qty);
  }

  static Future<void> clearCart() async {
    await ensureLoaded();
    cart.clear();
    await _persist();
  }

  static Future<void> addLocalOrder(Map<String, dynamic> order) async {
    await ensureLoaded();
    localOrders.insert(0, {
      ...order,
      // Stamp the owner so the record stays attributable (and
      // migratable) even outside its namespace.
      'ownerUid': _recordOwner(order) ?? activeUid ?? _guestScope,
    });
    await _persist();
  }

  static Future<void> addLocalAppointment(
    Map<String, dynamic> appointment,
  ) async {
    await ensureLoaded();
    localAppointments.insert(0, {
      ...appointment,
      'ownerUid': _recordOwner(appointment) ?? activeUid ?? _guestScope,
    });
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
