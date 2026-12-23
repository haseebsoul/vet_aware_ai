import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_catalog.dart';
import '../services/catalog_repository.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../design_system/motion.dart';
import '../widgets/logout_button.dart';

/// Admin dashboard: Overview / Users / Doctors verification / Adoption /
/// Store / Orders.
///
/// Access is gated by the `role` field on `users/{uid}`: only
/// `role == 'admin'` reads real Firestore collections (enforced again
/// by firestore.rules). Anyone else sees an honest locked screen.
/// Admins can seed the bundled catalog into `adoptionListings` /
/// `products` from the Overview tab.
class AdminScreen extends StatefulWidget {
  /// Test seam; production signs out of Firebase.
  final Future<void> Function()? onLogout;

  /// Test seams (null in production): skip the Firestore role check
  /// and feed synthetic overview counts, so the populated admin
  /// dashboard can be screenshot-tested without a live admin session.
  final bool? initialIsAdmin;
  final Map<String, int>? overviewCountsOverride;
  const AdminScreen({
    super.key,
    this.onLogout,
    this.initialIsAdmin,
    this.overviewCountsOverride,
  });
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  bool _checking = true;
  bool _isAdmin = false;
  bool _seeding = false;
  String? _role;
  int _tab = 0;

  static const _tabs = [
    'Overview',
    'Users',
    'Doctors',
    'Adoption',
    'Store',
    'Orders',
  ];

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    if (widget.initialIsAdmin != null) {
      _isAdmin = widget.initialIsAdmin!;
      _role = _isAdmin ? 'admin' : 'owner';
      if (mounted) setState(() => _checking = false);
      return;
    }
    final uid = FirebaseAuthService.uid;
    if (uid != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        _role = doc.data()?['role'] as String?;
        _isAdmin = _role == 'admin';
      } catch (_) {
        _isAdmin = false;
      }
    }
    if (mounted) setState(() => _checking = false);
  }

  /// Visible logout, unified with every other role via
  /// confirmAndLogout (confirm, sign out, clear session state,
  /// reset to /landing).
  Future<void> _logout() =>
      confirmAndLogout(context, onLogout: widget.onLogout);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF4F3F0),
      appBar: AppBar(
        backgroundColor: Color(0xFFF4F3F0),
        title: const Text('Admin'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
        actions: [
          if (FirebaseAuthService.isSignedIn || widget.onLogout != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB3261E),
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: const Color(0xFFB3261E).withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
                onPressed: _logout,
                icon: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFB3261E),
                  size: 18,
                ),
                label: const Text(
                  'Log Out',
                  style: TextStyle(
                    color: Color(0xFFB3261E),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _checking
            ? const SkeletonList(count: 3)
            : !_isAdmin
            ? _locked()
            : Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                    child: Row(
                      children: [
                        for (var i = 0; i < _tabs.length; i++)
                          FilterPill(
                            label: _tabs[i],
                            selected: _tab == i,
                            onTap: () => setState(() => _tab = i),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: FadeSlideSwitcher(
                      child: KeyedSubtree(
                        key: ValueKey(_tab),
                        child: _section(_tab),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _locked() {
    final signedIn = FirebaseAuthService.isSignedIn;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 110),
      child: Column(
        children: [
          const Icon(
            Icons.admin_panel_settings_rounded,
            size: 56,
            color: Color(0xFF171717),
          ),
          const SizedBox(height: 16),
          const Text(
            'Admin access required',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            signedIn
                ? 'Your account role is "${_role ?? 'owner'}". Only '
                      'accounts with role "admin" (set on your '
                      'users/{uid} document by an existing admin or in '
                      'the Firebase console) can open the real admin '
                      'dashboard.'
                : 'Sign in with an admin account to open the real '
                      'admin dashboard. Admin is granted by setting '
                      'role: "admin" on the user\'s Firestore document.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF76716C), height: 1.45),
          ),
          const SizedBox(height: 22),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Color(0xFF171717)),
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Back'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pushNamed('/doctors'),
            child: const Text('Browse doctors'),
          ),
        ],
      ),
    );
  }

  Widget _section(int tab) {
    return switch (tab) {
      0 => _overview(),
      1 => _users(),
      2 => _doctors(),
      3 => _collectionList(
        collection: 'adoptionListings',
        emptyTitle: 'No adoption listings',
        emptyMessage:
            'The adoptionListings collection is empty. Discover '
            'shows the bundled catalog '
            '(${demoAdoptionPets.length} listings) until you seed '
            'it from the Overview tab.',
        titleKeys: const ['name', 'title'],
        subtitleKeys: const ['species', 'city', 'status'],
      ),
      4 => _collectionList(
        collection: 'products',
        emptyTitle: 'No store products in Firestore',
        emptyMessage:
            'The products collection is empty. The Store shows '
            'the bundled catalog '
            '(${demoStoreProducts.length} products) until you seed '
            'it from the Overview tab.',
        titleKeys: const ['name', 'title'],
        subtitleKeys: const ['category', 'pricePkr', 'stock'],
      ),
      _ => _orders(),
    };
  }

  // ---------- Real (admin) sections ----------

  Widget _overview() {
    Widget countCard(
      String label,
      IconData icon,
      Stream<int> stream,
      int tab,
      Color pastel,
    ) {
      return StreamBuilder<int>(
        stream: stream,
        builder: (context, snap) => AnimatedReveal(
          child: PressScale(
            child: Card(
              margin: EdgeInsets.zero,
              color: pastel,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => setState(() => _tab = tab),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: Color(0xFF171717),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: Colors.white, size: 19),
                      ),
                      const SizedBox(height: 8),
                      if (snap.hasData && !snap.hasError)
                        AnimatedCounter(
                          value: snap.data!,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF202124),
                          ),
                        )
                      else
                        Text(
                          snap.hasError ? '—' : '…',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF202124),
                          ),
                        ),
                      Text(
                        label,
                        style: const TextStyle(color: Color(0xFF76716C)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Stream<int> countOf(String collection) {
      final override = widget.overviewCountsOverride?[collection];
      if (override != null) return Stream.value(override);
      return FirebaseFirestore.instance
          .collection(collection)
          .snapshots()
          .map((s) => s.docs.length);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: [
        const Text(
          'Overview',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Live counts from Firestore. Tap a card to open its section.',
          style: TextStyle(color: Color(0xFF76716C)),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.18,
          children: [
            countCard(
              'Users',
              Icons.people_rounded,
              countOf('users'),
              1,
              const Color(0xFFDCD1ED),
            ),
            countCard(
              'Doctor profiles',
              Icons.medical_services_rounded,
              countOf('doctors'),
              2,
              const Color(0xFFC8DFDC),
            ),
            countCard(
              'Adoption listings',
              Icons.pets_rounded,
              countOf('adoptionListings'),
              3,
              const Color(0xFFF8E5A5),
            ),
            countCard(
              'Store products',
              Icons.storefront_rounded,
              countOf('products'),
              4,
              const Color(0xFFB9C6E3),
            ),
            countCard(
              'Appointments',
              Icons.calendar_month_rounded,
              countOf('appointments'),
              1,
              const Color(0xFFC8DFDC),
            ),
            countCard(
              'Orders (all users)',
              Icons.receipt_long_rounded,
              widget.overviewCountsOverride?['orders'] != null
                  ? Stream.value(widget.overviewCountsOverride!['orders']!)
                  : FirebaseFirestore.instance
                        .collectionGroup('orders')
                        .snapshots()
                        .map((s) => s.docs.length),
              5,
              const Color(0xFFDCD1ED),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(22)),
          ),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Seed catalog to Firestore',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  'Writes the bundled catalog '
                  '(${demoAdoptionPets.length} adoption listings + '
                  '${demoStoreProducts.length} products) into the '
                  'adoptionListings and products collections, so '
                  'Discover and Store read live Firestore data. '
                  'Safe to run again; documents are overwritten '
                  'by id.',
                  style: const TextStyle(color: Color(0xFF76716C), height: 1.4),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Color(0xFF171717),
                  ),
                  onPressed: _seeding ? null : _seedCatalog,
                  icon: const Icon(Icons.cloud_upload_rounded),
                  label: Text(
                    _seeding ? 'Seeding…' : 'Seed catalog to Firestore',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _seedCatalog() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _seeding = true);
    try {
      final written = await CatalogRepository.seedCatalogToFirestore();
      messenger.showSnackBar(
        SnackBar(content: Text('Catalog seeded: $written documents written.')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Seeding failed (admin role required): $e')),
      );
    }
    if (mounted) setState(() => _seeding = false);
  }

  Widget _users() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'Users unavailable',
            message: 'Could not load users. Check Firestore rules.',
          );
        }
        if (!snap.hasData) {
          return const SkeletonList(count: 3);
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No user documents',
            message: 'No users/{uid} documents exist yet.',
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            for (final d in docs) ...[
              _userCard(d.id, d.data()),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }

  Widget _userCard(String uid, Map<String, dynamic> data) {
    final role = '${data['role'] ?? 'owner'}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(0xFFE2DED8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${data['displayName'] ?? data['email'] ?? uid}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  '${data['email'] ?? uid}',
                  style: const TextStyle(
                    color: Color(0xFF76716C),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          DropdownButton<String>(
            value: const ['owner', 'doctor', 'admin', 'clinic', 'shelter', 'vendor']
                    .contains(role)
                ? role
                : 'owner',
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'owner', child: Text('owner')),
              DropdownMenuItem(value: 'doctor', child: Text('doctor')),
              DropdownMenuItem(value: 'admin', child: Text('admin')),
              DropdownMenuItem(value: 'clinic', child: Text('clinic')),
              DropdownMenuItem(value: 'shelter', child: Text('shelter')),
              DropdownMenuItem(value: 'vendor', child: Text('vendor')),
            ],
            // Never let an administrator remove their own access.
            onChanged: uid == FirebaseAuthService.uid
                ? null
                : (v) async {
              if (v == null || v == role) return;
              try {
                var claimsUpdated = false;
                try {
                  await FirebaseFunctions.instance
                      .httpsCallable('updateUserRole')
                      .call({'uid': uid, 'role': v});
                  claimsUpdated = true;
                } on FirebaseFunctionsException catch (error) {
                  // Spark deployments do not have callable Functions.
                  // Only a missing/unavailable backend may use the legacy
                  // Firestore role path; permission errors must never fall back.
                  if (error.code != 'not-found' && error.code != 'unavailable') {
                    rethrow;
                  }
                }
                if (!claimsUpdated && role == 'admin' && v != 'admin') {
                  throw StateError(
                    'Admin demotion requires the secure callable or a trusted '
                    'Admin SDK script so the existing admin custom claim is revoked.',
                  );
                }
                if (!claimsUpdated) {
                  final db = FirebaseFirestore.instance;
                  final batch = db.batch();
                  batch.set(
                    db.collection('users').doc(uid),
                    {
                      'role': v,
                      if (v != 'doctor') ...{
                        'verified': false,
                        'credentialStatus': 'notApplicable',
                      },
                    },
                    SetOptions(merge: true),
                  );
                  if (v != 'doctor') {
                    final doctor = await db.collection('doctors').doc(uid).get();
                    if (doctor.exists) {
                      batch.set(
                        doctor.reference,
                        {
                          'verified': false,
                          'verifiedAt': null,
                          'verifiedBy': null,
                        },
                        SetOptions(merge: true),
                      );
                    }
                  }
                  await batch.commit();
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        claimsUpdated
                            ? 'Role and custom claims updated to $v.'
                            : 'Role updated to $v in Firestore. Custom claims were not changed because callable Functions are unavailable.',
                      ),
                    ),
                  );
                }
              } catch (error) {
                if (mounted) {
                  final message = error is StateError
                      ? error.message.toString()
                      : 'Role could not be updated. Check admin permissions and connection.';
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(message)),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _doctors() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('doctors').snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(
            icon: Icons.medical_services_outlined,
            title: 'Doctors unavailable',
            message: 'Could not load doctor profiles.',
          );
        }
        if (!snap.hasData) {
          return const SkeletonList(count: 3);
        }
        final docs = snap.data!.docs;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            if (docs.isEmpty)
              const EmptyState(
                icon: Icons.medical_services_outlined,
                title: 'No doctor profiles to verify',
                message:
                    'The doctors collection is empty. Registered '
                    'doctors appear here after saving their profile; '
                    'the public directory is shown separately in '
                    'the Doctors screen.',
              ),
            for (final d in docs) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Color(0xFFE2DED8)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${d.data()['name'] ?? d.id}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${d.data()['specialization'] ?? ''} · '
                            '${d.data()['clinic'] ?? ''}',
                            style: const TextStyle(color: Color(0xFF76716C)),
                          ),
                          Text(
                            d.data()['verified'] == true
                                ? 'Verified'
                                : 'Pending verification',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: d.data()['verified'] == true
                                  ? Color(0xFF2F6B5E)
                                  : Color(0xFF8A6D1F),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: d.data()['verified'] == true,
                      activeThumbColor: Color(0xFF171717),
                      onChanged: (v) async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          var claimsUpdated = false;
                          try {
                            await FirebaseFunctions.instance
                                .httpsCallable('verifyDoctor')
                                .call({'doctorUid': d.id, 'verified': v});
                            claimsUpdated = true;
                          } on FirebaseFunctionsException catch (error) {
                            if (error.code != 'not-found' &&
                                error.code != 'unavailable') {
                              rethrow;
                            }
                          }
                          if (!claimsUpdated) {
                            final db = FirebaseFirestore.instance;
                            final batch = db.batch();
                            final verifiedAt = v
                                ? FieldValue.serverTimestamp()
                                : null;
                            batch.set(
                              d.reference,
                              {
                                'verified': v,
                                'verifiedAt': verifiedAt,
                                'verifiedBy': v ? FirebaseAuthService.uid : null,
                              },
                              SetOptions(merge: true),
                            );
                            batch.set(
                              db.collection('users').doc(d.id),
                              {
                                'verified': v,
                                'credentialStatus': v ? 'verified' : 'rejected',
                                'verifiedAt': verifiedAt,
                              },
                              SetOptions(merge: true),
                            );
                            await batch.commit();
                          }
                        } catch (error) {
                          final message = error is StateError
                              ? error.message.toString()
                              : 'Verification could not be updated. Check admin permissions and connection.';
                          messenger.showSnackBar(
                            SnackBar(content: Text(message)),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }

  Widget _collectionList({
    required String collection,
    required String emptyTitle,
    required String emptyMessage,
    required List<String> titleKeys,
    required List<String> subtitleKeys,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return EmptyState(
            icon: Icons.cloud_off_rounded,
            title: '$collection unavailable',
            message: 'Could not load this collection.',
          );
        }
        if (!snap.hasData) {
          return const SkeletonList(count: 3);
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return EmptyState(
            icon: Icons.inbox_rounded,
            title: emptyTitle,
            message: emptyMessage,
          );
        }
        String pick(Map<String, dynamic> d, List<String> keys) {
          for (final k in keys) {
            if (d[k] != null && '${d[k]}'.isNotEmpty) return '${d[k]}';
          }
          return '';
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            for (final d in docs)
              Card(
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
                color: Colors.white,
                child: ListTile(
                  title: Text(
                    pick(d.data(), titleKeys).isEmpty
                        ? d.id
                        : pick(d.data(), titleKeys),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    subtitleKeys
                        .map((k) => pick(d.data(), [k]))
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete document',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete document?'),
                          content: Text(
                            'Delete ${d.id} from $collection? '
                            'This cannot be undone.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Keep'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Color(0xFF171717),
                              ),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        try {
                          await d.reference.delete();
                        } catch (_) {
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Delete failed.')),
                          );
                        }
                      }
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _orders() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collectionGroup('orders').snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'Orders unavailable',
            message:
                'Could not load orders. A collection-group index or '
                'rules update may be needed.',
          );
        }
        if (!snap.hasData) {
          return const SkeletonList(count: 3);
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'No orders yet',
            message:
                'No users/{uid}/orders documents exist. Orders '
                'placed while signed in will appear here.',
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            for (final d in docs)
              Card(
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
                color: Colors.white,
                child: ListTile(
                  title: Text(
                    d.id,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${d.data()['status'] ?? ''} · '
                    '${d.data()['customerName'] ?? ''} · '
                    '${d.data()['city'] ?? ''}',
                  ),
                  trailing: Text(
                    formatPkr((d.data()['totalPkr'] as num?) ?? 0),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF282828),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
