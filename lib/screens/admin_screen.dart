import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../data/demo_catalog.dart';
import '../data/doctors.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../design_system/motion.dart';

/// Admin dashboard: Overview / Users / Doctors verification / Adoption /
/// Store / Orders.
///
/// Access is gated by the `role` field on `users/{uid}`: only
/// `role == 'admin'` reads real Firestore collections (enforced again by
/// firestore.rules). Anyone else sees a locked screen with an optional,
/// clearly labelled SAMPLE preview built from demo data only.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  bool _checking = true;
  bool _isAdmin = false;
  bool _samplePreview = false;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BColors.background,
      appBar: AppBar(
        backgroundColor: BColors.background,
        title: const Text('Admin'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      body: SafeArea(
        child: _checking
            ? const SkeletonList(count: 3)
            : (!_isAdmin && !_samplePreview)
            ? _locked()
            : Column(
                children: [
                  if (!_isAdmin)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: SampleBanner(
                        text:
                            'SAMPLE PREVIEW — demo data only. Real '
                            'collections require an account with '
                            'role "admin".',
                      ),
                    ),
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
            color: BColors.burgundy,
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
            style: const TextStyle(color: BColors.muted, height: 1.45),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
            onPressed: () => setState(() => _samplePreview = true),
            icon: const Icon(Icons.visibility_rounded),
            label: const Text('Preview with sample data'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }

  Widget _section(int tab) {
    if (!_isAdmin) return _sampleSection(tab);
    return switch (tab) {
      0 => _overview(),
      1 => _users(),
      2 => _doctors(),
      3 => _collectionList(
        collection: 'adoptionListings',
        emptyTitle: 'No adoption listings',
        emptyMessage:
            'The adoptionListings collection is empty. Discover '
            'currently shows the labelled sample catalogue '
            '(${demoAdoptionPets.length} demo pets).',
        titleKeys: const ['name', 'title'],
        subtitleKeys: const ['species', 'city', 'status'],
      ),
      4 => _collectionList(
        collection: 'products',
        emptyTitle: 'No store products in Firestore',
        emptyMessage:
            'The products collection is empty. The Store currently '
            'shows the labelled sample catalogue '
            '(${demoStoreProducts.length} demo products).',
        titleKeys: const ['name', 'title'],
        subtitleKeys: const ['category', 'pricePkr', 'stock'],
      ),
      _ => _orders(),
    };
  }

  // ---------- Real (admin) sections ----------

  Widget _overview() {
    Widget countCard(String label, IconData icon, Stream<int> stream, int tab) {
      return StreamBuilder<int>(
        stream: stream,
        builder: (context, snap) => AnimatedReveal(
          child: PressScale(
            child: Card(
              margin: EdgeInsets.zero,
              color: BColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: BColors.border),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => setState(() => _tab = tab),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: BColors.burgundy),
                      const SizedBox(height: 8),
                      if (snap.hasData && !snap.hasError)
                        AnimatedCounter(
                          value: snap.data!,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      else
                        Text(
                          snap.hasError ? '—' : '…',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      Text(label, style: const TextStyle(color: BColors.muted)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Stream<int> countOf(String collection) => FirebaseFirestore.instance
        .collection(collection)
        .snapshots()
        .map((s) => s.docs.length);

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
          style: TextStyle(color: BColors.muted),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.45,
          children: [
            countCard('Users', Icons.people_rounded, countOf('users'), 1),
            countCard(
              'Doctor profiles',
              Icons.medical_services_rounded,
              countOf('doctors'),
              2,
            ),
            countCard(
              'Adoption listings',
              Icons.pets_rounded,
              countOf('adoptionListings'),
              3,
            ),
            countCard(
              'Store products',
              Icons.storefront_rounded,
              countOf('products'),
              4,
            ),
            countCard(
              'Appointments',
              Icons.calendar_month_rounded,
              countOf('appointments'),
              1,
            ),
            countCard(
              'Orders (all users)',
              Icons.receipt_long_rounded,
              FirebaseFirestore.instance
                  .collectionGroup('orders')
                  .snapshots()
                  .map((s) => s.docs.length),
              5,
            ),
          ],
        ),
      ],
    );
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
        color: BColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BColors.border),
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
                  style: const TextStyle(color: BColors.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          DropdownButton<String>(
            value: const ['owner', 'doctor', 'admin'].contains(role)
                ? role
                : 'owner',
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'owner', child: Text('owner')),
              DropdownMenuItem(value: 'doctor', child: Text('doctor')),
              DropdownMenuItem(value: 'admin', child: Text('admin')),
            ],
            onChanged: (v) async {
              if (v == null || v == role) return;
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .set({'role': v}, SetOptions(merge: true));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Role updated to $v.')),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Role could not be updated.')),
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
                    'The doctors collection is empty. The directory '
                    'currently shows labelled sample profiles; real '
                    'doctors appear here after saving their profile.',
              ),
            for (final d in docs) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: BColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: BColors.border),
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
                            style: const TextStyle(color: BColors.muted),
                          ),
                          Text(
                            d.data()['verified'] == true
                                ? 'Verified'
                                : 'Pending verification',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: d.data()['verified'] == true
                                  ? BColors.success
                                  : BColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: d.data()['verified'] == true,
                      activeThumbColor: BColors.burgundy,
                      onChanged: (v) async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          await d.reference.set({
                            'verified': v,
                          }, SetOptions(merge: true));
                        } catch (_) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Verification could not be updated.',
                              ),
                            ),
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
                color: BColors.surface,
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
                                backgroundColor: BColors.burgundy,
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
                'No users/{uid}/orders documents exist. Sandbox '
                'orders placed while signed in will appear here.',
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            for (final d in docs)
              Card(
                color: BColors.surface,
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
                      color: BColors.burgundyDark,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // ---------- Sample preview sections (demo data only) ----------

  Widget _sampleSection(int tab) {
    Widget tile(String title, String subtitle, {Widget? trailing}) => Card(
      color: BColors.surface,
      child: ListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: trailing ?? const SampleBadge(),
      ),
    );

    final children = switch (tab) {
      0 => [
        const Text(
          'Overview (sample)',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        tile('Users', 'Sample preview — sign in as admin for real counts'),
        tile('Doctor profiles', '${sampleDoctors.length} sample doctors'),
        tile('Adoption listings', '${demoAdoptionPets.length} demo pets'),
        tile('Store products', '${demoStoreProducts.length} demo products'),
        tile('Orders', 'Sandbox orders only in preview'),
      ],
      1 => [
        tile('Sample owner', 'role: owner (demo)'),
        tile('Sample doctor', 'role: doctor (demo)'),
        tile('Sample admin', 'role: admin (demo)'),
      ],
      2 => [
        for (final d in sampleDoctors)
          tile(
            d.name,
            '${d.specialization} · ${d.clinic} · pending verification '
            '(sample)',
          ),
      ],
      3 => [
        for (final p in demoAdoptionPets.take(20))
          tile(p.name, '${p.species} · ${p.breed} · ${p.city} (sample)'),
        tile('…and ${demoAdoptionPets.length - 20} more', 'Sample catalogue'),
      ],
      4 => [
        for (final p in demoStoreProducts.take(20))
          tile(
            p.name,
            '${p.category} · ${formatPkr(p.pricePkr)} · stock '
            '${p.stock} (sample)',
          ),
        tile('…and ${demoStoreProducts.length - 20} more', 'Sample catalogue'),
      ],
      _ => [
        tile(
          'sandbox-sample-order',
          'Sandbox order (demo) · ${formatPkr(4850)}',
        ),
      ],
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      children: children.scrollRevealed(),
    );
  }
}
