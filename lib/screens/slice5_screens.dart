import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/pet.dart';
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../services/pet_repository.dart';
import '../services/slice5_store.dart';
import '../services/organization_workspace_repository.dart';
import 'slice5_clinical.dart';

// ---------- shared UI helpers ----------
Widget s5Field(
  TextEditingController c,
  String label, {
  int lines = 1,
  TextInputType? keyboard,
  String? hint,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: TextField(
    controller: c,
    maxLines: lines,
    keyboardType: keyboard,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: BColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BColors.border),
      ),
    ),
  ),
);

Widget s5Primary(String label, VoidCallback? onPressed, {IconData? icon}) =>
    FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: BColors.burgundy,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
      ),
      onPressed: onPressed,
      icon: Icon(icon ?? Icons.check_rounded, size: 18),
      label: Text(label),
    );

void s5Snack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<void> s5Save(
  BuildContext context,
  Slice5Record record,
  String doneMessage,
) async {
  final synced = await Slice5Store.save(record);
  if (context.mounted) {
    s5Snack(
      context,
      Slice5Store.isSample(record)
          ? '$doneMessage Saved on this device only.'
          : synced
          ? doneMessage
          : '$doneMessage Saved on this device (offline cache) — it will sync when signed in/online.',
    );
  }
}

Widget s5Card({required Widget child}) => Card(
  margin: const EdgeInsets.only(bottom: 12),
  color: BColors.surface,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
    side: const BorderSide(color: BColors.border),
  ),
  child: Padding(padding: const EdgeInsets.all(16), child: child),
);

Widget s5SyncChip(Slice5Record r) => Chip(
  visualDensity: VisualDensity.compact,
  avatar: Icon(
    r['synced'] == true ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
    size: 15,
  ),
  label: Text(
    r['synced'] == true ? 'Synced' : 'On device',
    style: const TextStyle(fontSize: 11),
  ),
);

/// Rebuilds when Slice5Store changes; loads local + remote on entry.
class S5Loader extends StatefulWidget {
  final WidgetBuilder builder;
  const S5Loader({super.key, required this.builder});
  @override
  State<S5Loader> createState() => _S5LoaderState();
}

class _S5LoaderState extends State<S5Loader> {
  @override
  void initState() {
    super.initState();
    Slice5Store.ensureLoaded(refreshRemote: true);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: Slice5Store.version,
    builder: (context, _, _) => widget.builder(context),
  );
}

Scaffold s5Scaffold(String title, Widget body, {Widget? fab}) => Scaffold(
  backgroundColor: BColors.background,
  appBar: AppBar(backgroundColor: BColors.background, title: Text(title)),
  floatingActionButton: fab,
  body: SafeArea(child: body),
);

/// Pet-name picker: real pets when signed in, free text always available.
class PetNameField extends StatelessWidget {
  final TextEditingController controller;
  const PetNameField({super.key, required this.controller});
  @override
  Widget build(BuildContext context) {
    if (!FirebaseAuthService.isSignedIn) {
      return s5Field(controller, 'Pet name');
    }
    return StreamBuilder<List<Pet>>(
      stream: PetRepository.instance.watchPets(),
      builder: (context, snap) {
        final pets = snap.data ?? const <Pet>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            s5Field(controller, 'Pet name'),
            if (pets.isNotEmpty)
              Wrap(
                spacing: 8,
                children: [
                  for (final p in pets)
                    ActionChip(
                      avatar: const Icon(Icons.pets_rounded, size: 15),
                      label: Text(p.name),
                      onPressed: () => controller.text = p.name,
                    ),
                ],
              ),
            if (pets.isNotEmpty) const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}

// ---------- Hub ----------
class CareToolsScreen extends StatelessWidget {
  const CareToolsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final entries = <(IconData, String, String, Widget)>[
      (
        Icons.medication_rounded,
        'Medication tracker',
        'Doses, reminders checklist, stock & adherence',
        const MedicationTrackerScreen(),
      ),
      (
        Icons.family_restroom_rounded,
        'Family pet sharing',
        'Invite family with a 6-character code',
        const FamilySharingScreen(),
      ),
      (
        Icons.qr_code_2_rounded,
        'Emergency QR pet profile',
        'Scannable tag with owner & vet contacts',
        const EmergencyQrScreen(),
      ),
      (
        Icons.campaign_rounded,
        'Lost & Found board',
        'Post and browse lost/found pets',
        const LostFoundScreen(),
      ),
      (
        Icons.rate_review_rounded,
        'Reviews',
        'Rate a doctor after a completed appointment',
        const ReviewsScreen(),
      ),
      (
        Icons.medical_information_rounded,
        'Doctor clinical tools',
        'SOAP notes, prescriptions & lab requests',
        const DoctorClinicalScreen(),
      ),
      (
        Icons.local_hospital_rounded,
        'Clinic workspace',
        'Appointments, staff & services',
        const RoleDashboardScreen(role: 'clinic'),
      ),
      (
        Icons.home_work_rounded,
        'Shelter workspace',
        'Animals, adoptions & fosters',
        const RoleDashboardScreen(role: 'shelter'),
      ),
      (
        Icons.storefront_rounded,
        'Vendor workspace',
        'Products, orders & deliveries',
        const RoleDashboardScreen(role: 'vendor'),
      ),
    ];
    return s5Scaffold(
      'Care tools',
      S5Loader(
        builder: (context) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            for (final (icon, title, subtitle, page) in entries)
              s5Card(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: BColors.softAccent,
                    child: Icon(icon, color: BColors.burgundy),
                  ),
                  title: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(subtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      Navigator.of(context)
                          .push(MaterialPageRoute<void>(builder: (_) => page)),
                ),
              ),
            const OfflineCacheCard(),
          ],
        ),
      ),
    );
  }
}

/// Offline cache status + explanation (real counts from the store).
class OfflineCacheCard extends StatefulWidget {
  const OfflineCacheCard({super.key});
  @override
  State<OfflineCacheCard> createState() => _OfflineCacheCardState();
}

class _OfflineCacheCardState extends State<OfflineCacheCard> {
  String? _note;
  @override
  Widget build(BuildContext context) => s5Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.offline_bolt_rounded, color: BColors.burgundy),
            SizedBox(width: 8),
            Text(
              'Offline cache',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '${Slice5Store.records.length} care-tool records cached on '
          'this device · ${Slice5Store.unsyncedCount} waiting to sync'
          '${Slice5Store.lastSyncAt == null ? '' : ' · last synced ${Slice5Store.lastSyncAt!.toLocal()}'}.\n'
          'Everything here works offline and syncs to your account '
          'when you are signed in and back online.',
          style: const TextStyle(color: BColors.muted, height: 1.45),
        ),
        if (_note != null) ...[
          const SizedBox(height: 8),
          Text(_note!, style: const TextStyle(height: 1.45)),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            final note = await Slice5Store.enableOfflineCache();
            await Slice5Store.ensureLoaded(refreshRemote: true);
            if (mounted) setState(() => _note = note);
          },
          icon: const Icon(Icons.sync_rounded, size: 17),
          label: const Text('Enable & sync now'),
        ),
      ],
    ),
  );
}

// ---------- Medication tracker ----------
class MedicationTrackerScreen extends StatelessWidget {
  const MedicationTrackerScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final pet = TextEditingController();
    final med = TextEditingController();
    final dose = TextEditingController();
    final stock = TextEditingController(text: '14');
    var perDay = 2;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add medication'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PetNameField(controller: pet),
                s5Field(med, 'Medicine name'),
                s5Field(
                  dose,
                  'Dose (exactly as prescribed)',
                  hint: 'e.g. 1 tablet / 2.5 ml',
                ),
                Row(
                  children: [
                    const Text('Doses per day: '),
                    DropdownButton<int>(
                      value: perDay,
                      items: [
                        for (var i = 1; i <= 4; i++)
                          DropdownMenuItem(value: i, child: Text('$i')),
                      ],
                      onChanged: (v) => setState(() => perDay = v ?? 2),
                    ),
                  ],
                ),
                s5Field(
                  stock,
                  'Doses in stock',
                  keyboard: TextInputType.number,
                ),
                const Text(
                  'VetAware only tracks what your vet prescribed — it never '
                  'recommends a medicine or dose.',
                  style: TextStyle(color: BColors.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = MedicationLogic.validate(
      petName: pet.text,
      medicine: med.text,
      dose: dose.text,
      dosesPerDay: perDay,
    );
    if (error != null) {
      s5Snack(context, error);
      return;
    }
    await s5Save(context, {
      'kind': Slice5Kind.medication,
      'petName': pet.text.trim(),
      'medicine': med.text.trim(),
      'dose': dose.text.trim(),
      'dosesPerDay': perDay,
      'stock': int.tryParse(stock.text) ?? 0,
      'startIso': DateTime.now().toIso8601String(),
      'takenLog': <String>[],
    }, 'Medication added.');
  }

  @override
  Widget build(BuildContext context) => s5Scaffold(
    'Medication tracker',
    S5Loader(
      builder: (context) {
        final meds = Slice5Store.ofKind(Slice5Kind.medication);
        final today = DateTime.now();
        if (meds.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const EmptyState(
                icon: Icons.medication_outlined,
                title: 'No medications tracked yet',
                message:
                    'Add a medicine your vet prescribed and tick off each '
                    'dose. Stock and adherence are tracked for you.',
              ),
              s5Primary(
                'Add medication',
                () => _add(context),
                icon: Icons.add_rounded,
              ),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [for (final med in meds) _medCard(context, med, today)],
        );
      },
    ),
    fab: Builder(
      builder: (context) => FloatingActionButton.extended(
        backgroundColor: BColors.burgundy,
        foregroundColor: Colors.white,
        onPressed: () => _add(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
    ),
  );

  Widget _medCard(BuildContext context, Slice5Record med, DateTime today) {
    final perDay = (med['dosesPerDay'] as num?)?.toInt() ?? 1;
    final adherence = MedicationLogic.adherence(med, today);
    final low = MedicationLogic.isLowStock(med);
    return s5Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${med['medicine']} · ${med['petName']}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              s5SyncChip(med),
              IconButton(
                tooltip: 'Delete medication',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => Slice5Store.delete(med),
              ),
            ],
          ),
          Text(
            '${med['dose']} · $perDay× daily · stock ${med['stock']} doses',
            style: const TextStyle(color: BColors.muted),
          ),
          if (low)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: BColors.warning,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Low stock — about 3 days or less left.',
                    style: TextStyle(
                      color: BColors.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          if (adherence != null) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: adherence,
              color: BColors.burgundy,
              backgroundColor: BColors.chipFill,
            ),
            const SizedBox(height: 4),
            Text(
              'Adherence (7 days): ${(adherence * 100).round()}%',
              style: const TextStyle(color: BColors.muted, fontSize: 12.5),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            "Today's doses",
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (var slot = 0; slot < perDay; slot++)
                FilterChip(
                  label: Text(MedicationLogic.slotLabels[slot]),
                  selected: MedicationLogic.isTaken(med, today, slot),
                  onSelected: (_) async {
                    MedicationLogic.toggleDose(med, today, slot);
                    await Slice5Store.save(med);
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  med['stock'] = ((med['stock'] as num?)?.toInt() ?? 0) + 10;
                  await s5Save(context, med, 'Refill added (+10 doses).');
                },
                icon: const Icon(Icons.add_circle_outline_rounded, size: 16),
                label: const Text('Refill +10'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------- Family sharing ----------
class FamilySharingScreen extends StatefulWidget {
  final Pet? initialPet;
  const FamilySharingScreen({super.key, this.initialPet});
  @override
  State<FamilySharingScreen> createState() => _FamilySharingScreenState();
}

class _FamilySharingScreenState extends State<FamilySharingScreen> {
  final _petName = TextEditingController();
  final _redeem = TextEditingController();
  String _access = 'viewer';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _petName.text = widget.initialPet?.name ?? '';
  }

  @override
  void dispose() {
    _petName.dispose();
    _redeem.dispose();
    super.dispose();
  }

  Map<String, dynamic> _snapshot() {
    final p = widget.initialPet;
    return {
      'petName': _petName.text.trim(),
      'species': p?.species ?? '',
      'breed': p?.breed ?? '',
      'age': p?.age,
      'vaccination': p?.vaccinationStatus.label ?? '',
      'notes': p?.notes ?? '',
    };
  }

  Future<void> _create() async {
    if (_petName.text.trim().isEmpty) {
      s5Snack(context, 'Enter the pet to share.');
      return;
    }
    setState(() => _busy = true);
    final code = InviteCode.generate(Random.secure());
    final record = <String, dynamic>{
      'kind': Slice5Kind.familyShare,
      'code': code,
      'access': _access,
      'ownerName': FirebaseAuthService.displayName,
      'expiresAtIso': DateTime.now()
          .add(const Duration(days: 7))
          .toIso8601String(),
      'revoked': false,
      ..._snapshot(),
    };
    await s5Save(context, record, 'Invite code $code created (valid 7 days).');
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _redeemCode() async {
    final code = InviteCode.normalize(_redeem.text);
    if (!InviteCode.isValid(code)) {
      s5Snack(context, 'Enter a valid 6-character invite code.');
      return;
    }
    setState(() => _busy = true);
    final share = await Slice5Store.findShareByCode(code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (share == null) {
      s5Snack(
        context,
        'Code not found. Check the code, and that you are signed in — family shares sync through your account.',
      );
      return;
    }
    if (share['revoked'] == true) {
      s5Snack(context, 'This invite was revoked by the owner.');
      return;
    }
    if (InviteCode.isExpired(share, DateTime.now())) {
      s5Snack(context, 'This invite code has expired. Ask for a new one.');
      return;
    }
    await s5Save(context, {
      'kind': Slice5Kind.redeemedShare,
      'code': code,
      'access': share['access'],
      'ownerName': share['ownerName'],
      'petName': share['petName'],
      'species': share['species'],
      'breed': share['breed'],
      'age': share['age'],
      'vaccination': share['vaccination'],
      'notes': share['notes'],
    }, '${share['petName']} added to your shared pets.');
    _redeem.clear();
  }

  @override
  Widget build(BuildContext context) => s5Scaffold(
    'Family pet sharing',
    S5Loader(
      builder: (context) {
        final mine = Slice5Store.ofKind(Slice5Kind.familyShare);
        final shared = Slice5Store.ofKind(Slice5Kind.redeemedShare);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            const Text(
              'Share a pet summary with family. They redeem the code '
              'in VetAware and see the shared snapshot; you can revoke '
              'or refresh it any time. Codes expire after 7 days.',
              style: TextStyle(color: BColors.muted, height: 1.45),
            ),
            const SizedBox(height: 16),
            s5Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Create invite',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  PetNameField(controller: _petName),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final a in ['viewer', 'editor'])
                        FilterPill(
                          label: a == 'viewer' ? 'Can view' : 'Can help edit',
                          selected: _access == a,
                          onTap: () => setState(() => _access = a),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  s5Primary(
                    'Generate invite code',
                    _busy ? null : _create,
                    icon: Icons.qr_code_rounded,
                  ),
                ],
              ),
            ),
            for (final s in mine)
              s5Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${s['petName']} · code ${s['code']}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        s5SyncChip(s),
                      ],
                    ),
                    Text(
                      '${s['access'] == 'editor' ? 'Can help edit' : 'Can view'} · '
                      '${s['revoked'] == true
                          ? 'REVOKED'
                          : InviteCode.isExpired(s, DateTime.now())
                          ? 'EXPIRED'
                          : 'active until ${'${s['expiresAtIso']}'.split('T').first}'}',
                      style: const TextStyle(color: BColors.muted),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: '${s['code']}'),
                            );
                            if (context.mounted) {
                              s5Snack(context, 'Invite code copied.');
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copy code'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            s.addAll(_snapshot());
                            s['expiresAtIso'] = DateTime.now()
                                .add(const Duration(days: 7))
                                .toIso8601String();
                            s['revoked'] = false;
                            await s5Save(
                              context,
                              s,
                              'Shared snapshot refreshed, code renewed.',
                            );
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Refresh & renew'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            s['revoked'] = true;
                            await s5Save(context, s, 'Invite revoked.');
                          },
                          icon: const Icon(Icons.block_rounded, size: 16),
                          label: const Text('Revoke'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            s5Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Redeem an invite',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  s5Field(_redeem, 'Invite code', hint: 'e.g. K7PX2Q'),
                  s5Primary(
                    'Redeem code',
                    _busy ? null : _redeemCode,
                    icon: Icons.key_rounded,
                  ),
                ],
              ),
            ),
            if (shared.isNotEmpty) ...[
              const Text(
                'Shared with you',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              for (final s in shared)
                s5Card(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: BColors.softAccent,
                      child: Icon(Icons.pets_rounded, color: BColors.burgundy),
                    ),
                    title: Text(
                      '${s['petName']}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${s['species']} ${s['breed']} · shared by ${s['ownerName']} · ${s['access']}\nVaccination: ${s['vaccination']}${'${s['notes'] ?? ''}'.isEmpty ? '' : '\n${s['notes']}'}',
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove shared pet',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Slice5Store.delete(s),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );
}

// ---------- Emergency QR ----------
class EmergencyQrScreen extends StatefulWidget {
  final Pet? initialPet;
  const EmergencyQrScreen({super.key, this.initialPet});
  @override
  State<EmergencyQrScreen> createState() => _EmergencyQrScreenState();
}

class _EmergencyQrScreenState extends State<EmergencyQrScreen> {
  final _petName = TextEditingController();
  final _species = TextEditingController();
  final _breed = TextEditingController();
  final _conditions = TextEditingController();
  final _medications = TextEditingController();
  final _owner = TextEditingController();
  final _phone = TextEditingController();
  final _vet = TextEditingController();
  final _vetPhone = TextEditingController();
  bool _includePhone = true;
  Slice5Record? _saved;

  @override
  void initState() {
    super.initState();
    final p = widget.initialPet;
    _petName.text = p?.name ?? '';
    _species.text = p?.species ?? '';
    _breed.text = p?.breed ?? '';
    _owner.text = FirebaseAuthService.displayName;
    Slice5Store.ensureLoaded().then((_) {
      final existing = Slice5Store.ofKind(Slice5Kind.emergencyProfile)
          .firstOrNull;
      if (existing != null && mounted && _petName.text.isEmpty) {
        setState(() {
          _saved = existing;
          _petName.text = '${existing['petName'] ?? ''}';
          _species.text = '${existing['species'] ?? ''}';
          _breed.text = '${existing['breed'] ?? ''}';
          _conditions.text = '${existing['conditions'] ?? ''}';
          _medications.text = '${existing['medications'] ?? ''}';
          _owner.text = '${existing['ownerName'] ?? ''}';
          _phone.text = '${existing['phone'] ?? ''}';
          _vet.text = '${existing['vetName'] ?? ''}';
          _vetPhone.text = '${existing['vetPhone'] ?? ''}';
          _includePhone = existing['includePhone'] == true;
        });
      }
    });
  }

  @override
  void dispose() {
    for (final c in [
      _petName,
      _species,
      _breed,
      _conditions,
      _medications,
      _owner,
      _phone,
      _vet,
      _vetPhone,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Slice5Record _profile() => {
    if (_saved != null) 'id': _saved!['id'],
    'kind': Slice5Kind.emergencyProfile,
    'petName': _petName.text.trim(),
    'species': _species.text.trim(),
    'breed': _breed.text.trim(),
    'age': widget.initialPet?.age,
    'conditions': _conditions.text.trim(),
    'medications': _medications.text.trim(),
    'vaccination': widget.initialPet?.vaccinationStatus.label ?? '',
    'ownerName': _owner.text.trim(),
    'phone': _phone.text.trim(),
    'includePhone': _includePhone,
    'vetName': _vet.text.trim(),
    'vetPhone': _vetPhone.text.trim(),
  };

  @override
  Widget build(BuildContext context) {
    final profile = _profile();
    final error = EmergencyPayload.validate(profile);
    final payload = error == null ? EmergencyPayload.build(profile) : '';
    return s5Scaffold(
      'Emergency QR profile',
      ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          const Text(
            'Print or screenshot this QR for the collar tag. Anyone who '
            'scans it sees exactly the text below — no app or account '
            'needed — so only include what you are happy to share.',
            style: TextStyle(color: BColors.muted, height: 1.45),
          ),
          const SizedBox(height: 16),
          if (error == null)
            s5Card(
              child: Column(
                children: [
                  QrImageView(
                    data: payload,
                    version: QrVersions.auto,
                    size: 230,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: BColors.ink,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: BColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    payload,
                    style: const TextStyle(fontSize: 12.5, height: 1.4),
                  ),
                ],
              ),
            )
          else
            SampleBanner(text: error),
          const SizedBox(height: 8),
          PetNameField(controller: _petName),
          Row(
            children: [
              Expanded(child: s5Field(_species, 'Species')),
              const SizedBox(width: 12),
              Expanded(child: s5Field(_breed, 'Breed')),
            ],
          ),
          s5Field(_conditions, 'Conditions / allergies'),
          s5Field(_medications, 'Current medications'),
          s5Field(_owner, 'Owner name'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show my phone number on the tag'),
            value: _includePhone,
            onChanged: (v) => setState(() => _includePhone = v),
          ),
          if (_includePhone)
            s5Field(_phone, 'Owner phone', keyboard: TextInputType.phone),
          s5Field(_vet, 'Vet / clinic name'),
          s5Field(_vetPhone, 'Vet phone', keyboard: TextInputType.phone),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              s5Primary('Save profile', () async {
                final p = _profile();
                final e = EmergencyPayload.validate(p);
                if (e != null) {
                  s5Snack(context, e);
                  return;
                }
                await s5Save(context, p, 'Emergency profile saved.');
                if (mounted) setState(() => _saved = p);
              }, icon: Icons.save_rounded),
              OutlinedButton.icon(
                onPressed: error == null
                    ? () async {
                        await Clipboard.setData(ClipboardData(text: payload));
                        if (context.mounted) {
                          s5Snack(context, 'Tag text copied.');
                        }
                      }
                    : null,
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copy tag text'),
              ),
            ],
          ),
          // Live preview refresh as fields change.
          TextButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Refresh QR code'),
          ),
        ],
      ),
    );
  }
}

// ---------- Lost & Found ----------
class LostFoundScreen extends StatelessWidget {
  const LostFoundScreen({super.key});

  Future<void> _post(BuildContext context) async {
    final pet = TextEditingController();
    final species = TextEditingController(text: 'Dog');
    final area = TextEditingController();
    final contact = TextEditingController();
    final desc = TextEditingController();
    var type = 'lost';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('New Lost & Found post'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    FilterPill(
                      label: 'Lost pet',
                      selected: type == 'lost',
                      onTap: () => setState(() => type = 'lost'),
                    ),
                    FilterPill(
                      label: 'Found pet',
                      selected: type == 'found',
                      onTap: () => setState(() => type = 'found'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PetNameField(controller: pet),
                s5Field(species, 'Species'),
                s5Field(area, 'Area / neighbourhood'),
                s5Field(
                  contact,
                  'Contact for sightings',
                  hint: 'Phone or email shown on the board',
                ),
                s5Field(
                  desc,
                  'Description',
                  lines: 3,
                  hint: 'Colour, collar, temperament…',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Post'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final record = <String, dynamic>{
      'kind': Slice5Kind.lostFound,
      'postType': type,
      'petName': pet.text.trim(),
      'species': species.text.trim(),
      'area': area.text.trim(),
      'contact': contact.text.trim(),
      'description': desc.text.trim(),
      'status': 'open',
      'posterName': FirebaseAuthService.displayName,
    };
    final error = LostFoundLogic.validate(record);
    if (error != null) {
      s5Snack(context, error);
      return;
    }
    await s5Save(context, record, 'Posted to the Lost & Found board.');
  }

  @override
  Widget build(BuildContext context) => _LostFoundBody(onPost: _post);
}

class _LostFoundBody extends StatefulWidget {
  final Future<void> Function(BuildContext) onPost;
  const _LostFoundBody({required this.onPost});
  @override
  State<_LostFoundBody> createState() => _LostFoundBodyState();
}

class _LostFoundBodyState extends State<_LostFoundBody> {
  String _type = 'all';
  final _query = TextEditingController();
  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => s5Scaffold(
    'Lost & Found',
    S5Loader(
      builder: (context) {
        final posts = LostFoundLogic.filter(
          Slice5Store.ofKind(Slice5Kind.lostFound),
          type: _type,
          query: _query.text,
        );
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          children: [
            TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search name, species, area…',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: BColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final (value, label) in [
                  ('all', 'All'),
                  ('lost', 'Lost'),
                  ('found', 'Found'),
                ])
                  FilterPill(
                    label: label,
                    selected: _type == value,
                    onTap: () => setState(() => _type = value),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (posts.isEmpty)
              const EmptyState(
                icon: Icons.campaign_outlined,
                title: 'No posts yet',
                message:
                    'Lost or found a pet? Post it here so other '
                    'VetAware owners nearby can help. Posts are real — '
                    'nothing is pre-filled.',
              )
            else
              for (final p in posts) _postCard(context, p),
          ],
        );
      },
    ),
    fab: Builder(
      builder: (context) => FloatingActionButton.extended(
        backgroundColor: BColors.burgundy,
        foregroundColor: Colors.white,
        onPressed: () => widget.onPost(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Post'),
      ),
    ),
  );

  Widget _postCard(BuildContext context, Slice5Record p) {
    final mine =
        p['ownerUid'] == FirebaseAuthService.uid || p['ownerUid'] == 'local';
    final reunited = p['status'] == 'reunited';
    return s5Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SampleBadge(
                label: reunited
                    ? 'REUNITED'
                    : p['postType'] == 'lost'
                    ? 'LOST'
                    : 'FOUND',
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${p['petName']} · ${p['species']}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              s5SyncChip(p),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Area: ${p['area']} · posted by ${p['posterName']}',
            style: const TextStyle(color: BColors.muted),
          ),
          if ('${p['description'] ?? ''}'.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('${p['description']}'),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: '${p['contact']}'),
                  );
                  if (context.mounted) {
                    s5Snack(context, 'Contact copied: ${p['contact']}');
                  }
                },
                icon: const Icon(Icons.contact_phone_rounded, size: 16),
                label: Text('Contact: ${p['contact']}'),
              ),
              if (mine && !reunited)
                OutlinedButton.icon(
                  onPressed: () async {
                    p['status'] = 'reunited';
                    await s5Save(context, p, 'Marked reunited.');
                  },
                  icon: const Icon(Icons.celebration_rounded, size: 16),
                  label: const Text('Mark reunited'),
                ),
              if (mine)
                IconButton(
                  tooltip: 'Delete post',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => Slice5Store.delete(p),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------- Reviews after appointment ----------
class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});
  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  List<Map<String, dynamic>> _completed = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Slice5Store.ensureLoaded(refreshRemote: true);
    await LocalStore.ensureLoaded();
    final local = LocalStore.localAppointments
        .where((a) => a['status'] == 'completed')
        .map((a) => {...a, 'isSampleDoctor': a['isSampleDoctor'] == true})
        .toList();
    var remote = <Map<String, dynamic>>[];
    final uid = FirebaseAuthService.uid;
    if (uid != null) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('appointments')
            .where('ownerUid', isEqualTo: uid)
            .get();
        remote = snap.docs
            .map((d) => {...d.data(), 'id': d.id})
            .where((a) => a['status'] == 'completed')
            .toList();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _completed = [...remote, ...local];
        _loading = false;
      });
    }
  }

  Future<void> _review(Map<String, dynamic> appt) async {
    final existing = Slice5Store.ofKind(Slice5Kind.review)
        .where((r) => r['appointmentId'] == appt['id'])
        .firstOrNull;
    var stars = (existing?['stars'] as num?)?.toInt() ?? 5;
    final comment = TextEditingController(
      text: '${existing?['comment'] ?? ''}',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Review ${appt['doctorName']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i stars',
                      icon: Icon(
                        i <= stars
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        color: BColors.star,
                        size: 32,
                      ),
                      onPressed: () => setState(() => stars = i),
                    ),
                ],
              ),
              s5Field(comment, 'Your review (optional)', lines: 3),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save review'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final error = ReviewLogic.validate(stars: stars, comment: comment.text);
    if (error != null) {
      s5Snack(context, error);
      return;
    }
    await s5Save(context, {
      if (existing != null) 'id': existing['id'],
      'kind': Slice5Kind.review,
      'appointmentId': appt['id'],
      'doctorId': appt['doctorId'],
      'doctorName': appt['doctorName'],
      'isSampleDoctor': appt['isSampleDoctor'] == true,
      // Legacy on-device reviews stay on-device only.
      'sample': appt['isSampleDoctor'] == true,
      'stars': stars,
      'comment': comment.text.trim(),
      'reviewerName': FirebaseAuthService.displayName,
    }, 'Thanks — review saved.');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => s5Scaffold(
    'Reviews',
    S5Loader(
      builder: (context) {
        final reviews = Slice5Store.ofKind(Slice5Kind.review);
        if (_loading) {
          return const Center(
            child: CircularProgressIndicator(color: BColors.burgundy),
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            const Text(
              'Reviews unlock after an appointment is completed, so '
              'every rating here is tied to a real visit.',
              style: TextStyle(color: BColors.muted, height: 1.45),
            ),
            const SizedBox(height: 16),
            if (_completed.isEmpty)
              EmptyState(
                icon: Icons.rate_review_outlined,
                title: 'No completed appointments yet',
                message:
                    'Book a doctor and complete the visit — then you '
                    'can rate it here.',
                actionLabel: 'Find a doctor',
                onAction: () => Navigator.of(context).pushNamed('/doctors'),
              )
            else
              for (final a in _completed)
                s5Card(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: BColors.softAccent,
                      child: Icon(
                        Icons.medical_services_rounded,
                        color: BColors.burgundy,
                      ),
                    ),
                    title: Text(
                      '${a['doctorName']}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${a['petName']} · ${a['dateIso']} ${a['slot']}',
                    ),
                    trailing: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: BColors.burgundy,
                      ),
                      onPressed: () => _review(a),
                      child: Text(
                        reviews.any((r) => r['appointmentId'] == a['id'])
                            ? 'Edit review'
                            : 'Review',
                      ),
                    ),
                  ),
                ),
            if (reviews.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Your reviews · average ${ReviewLogic.average(reviews)?.toStringAsFixed(1)} ★',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              for (final r in reviews)
                s5Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${r['doctorName']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          s5SyncChip(r),
                        ],
                      ),
                      Row(
                        children: [
                          for (var i = 1; i <= 5; i++)
                            Icon(
                              i <= ((r['stars'] as num?)?.toInt() ?? 0)
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: BColors.star,
                              size: 18,
                            ),
                        ],
                      ),
                      if ('${r['comment'] ?? ''}'.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text('${r['comment']}'),
                        ),
                    ],
                  ),
                ),
            ],
          ],
        );
      },
    ),
  );
}

// ---------- Clinic / shelter / vendor dashboards ----------
class RoleDashboardScreen extends StatefulWidget {
  final String role;
  const RoleDashboardScreen({super.key, required this.role});
  @override
  State<RoleDashboardScreen> createState() => _RoleDashboardScreenState();
}

class _RoleDashboardScreenState extends State<RoleDashboardScreen> {
  final _repository = OrganizationWorkspaceRepository();
  String? _accountRole;
  String? _loadError;
  bool _preparing = true;
  bool _saving = false;

  String get _title => switch (widget.role) {
    'clinic' => 'Clinic workspace',
    'shelter' => 'Shelter workspace',
    _ => 'Vendor workspace',
  };

  String get _description => switch (widget.role) {
    'clinic' => 'Manage clinic appointments, staff and services.',
    'shelter' => 'Manage shelter animals, adoption cases and foster placements.',
    _ => 'Manage vendor products, orders and deliveries.',
  };

  bool get _canManage => _accountRole == widget.role;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      final role = await FirebaseAuthService.fetchRoleValue(forceRefresh: true);
      _accountRole = role;
      if (role == widget.role) await _repository.ensureWorkspace(widget.role);
    } catch (error) {
      _loadError = error.toString();
    }
    if (mounted) setState(() => _preparing = false);
  }

  Future<void> _add() async {
    if (!_canManage || _saving) return;
    final title = TextEditingController();
    final detail = TextEditingController();
    var category = RoleLogic.categories[widget.role]!.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Add to $_title'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final item in RoleLogic.categories[widget.role]!)
                      FilterPill(
                        label: item,
                        selected: category == item,
                        onTap: () => setDialogState(() => category = item),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                s5Field(
                  title,
                  'Title',
                  hint: switch (widget.role) {
                    'clinic' => 'e.g. Vaccination appointment — 10 AM',
                    'shelter' => 'e.g. Bella — Labrador, 2 years',
                    _ => 'e.g. Premium cat food — 2 kg',
                  },
                ),
                s5Field(detail, 'Details', lines: 3),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) {
      title.dispose();
      detail.dispose();
      return;
    }
    if (title.text.trim().isEmpty) {
      title.dispose();
      detail.dispose();
      s5Snack(context, 'Enter a title.');
      return;
    }

    setState(() => _saving = true);
    try {
      await _repository.createRecord(
        role: widget.role,
        category: category,
        title: title.text,
        detail: detail.text,
        status: RoleLogic.statuses[widget.role]!.first,
      );
      if (mounted) s5Snack(context, 'Saved to your ${widget.role} workspace.');
    } catch (error) {
      if (mounted) s5Snack(context, 'Could not save workspace record: $error');
    } finally {
      title.dispose();
      detail.dispose();
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _advance(String id, String current) async {
    try {
      await _repository.updateStatus(
        role: widget.role,
        recordId: id,
        status: RoleLogic.nextStatus(widget.role, current),
      );
    } catch (error) {
      if (mounted) s5Snack(context, 'Status update failed: $error');
    }
  }

  Future<void> _delete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete workspace record?'),
        content: const Text('This permanently removes this record.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _repository.deleteRecord(role: widget.role, recordId: id);
    } catch (error) {
      if (mounted) s5Snack(context, 'Delete failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) => s5Scaffold(
    _title,
    _preparing
        ? const Center(child: CircularProgressIndicator())
        : !_canManage
        ? ListView(
            padding: const EdgeInsets.all(20),
            children: [
              SampleBanner(
                text: _accountRole == 'admin'
                    ? 'ADMIN VIEW — sign in with an assigned ${widget.role} account to manage its workspace. This screen does not create personal or sample organization records.'
                    : 'ACCESS RESTRICTED — this workspace requires a ${widget.role} account. Current account role: ${_accountRole ?? 'unknown'}.',
              ),
              const SizedBox(height: 14),
              EmptyState(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Organization account required',
                message: _loadError ?? _description,
              ),
            ],
          )
        : _loadError != null
        ? EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Workspace unavailable',
            message: _loadError!,
          )
        : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _repository.watchRecords(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Could not load $_title',
                  message: 'Check your connection and workspace permissions.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs;
              final records = docs.map((d) => d.data()).toList();
              final stats = RoleLogic.stats(records);
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                children: [
                  Text(_description, style: const TextStyle(color: BColors.muted)),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in RoleLogic.categories[widget.role]!)
                        Chip(
                          avatar: const Icon(Icons.dashboard_rounded, size: 15),
                          label: Text('$category: ${stats['cat:$category'] ?? 0}'),
                        ),
                      Chip(
                        avatar: const Icon(Icons.summarize_rounded, size: 15),
                        label: Text('Total: ${stats['total'] ?? 0}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (docs.isEmpty)
                    EmptyState(
                      icon: Icons.dashboard_customize_outlined,
                      title: 'Workspace is empty',
                      message: _description,
                      actionLabel: 'Add first record',
                      onAction: _add,
                    )
                  else
                    for (final doc in docs)
                      s5Card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${doc.data()['title'] ?? 'Untitled'}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                StatusBadge(label: '${doc.data()['status'] ?? 'open'}'),
                              ],
                            ),
                            Text(
                              '${doc.data()['category'] ?? ''}',
                              style: const TextStyle(color: BColors.muted),
                            ),
                            if ('${doc.data()['detail'] ?? ''}'.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text('${doc.data()['detail']}'),
                              ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _advance(
                                    doc.id,
                                    '${doc.data()['status'] ?? ''}',
                                  ),
                                  icon: const Icon(Icons.next_plan_rounded, size: 16),
                                  label: Text(
                                    "Move to ${RoleLogic.nextStatus(widget.role, doc.data()['status']?.toString() ?? '')}",
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete record',
                                  icon: const Icon(Icons.delete_outline_rounded),
                                  onPressed: () => _delete(doc.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                ],
              );
            },
          ),
    fab: _canManage && !_preparing
        ? FloatingActionButton.extended(
            backgroundColor: BColors.burgundy,
            foregroundColor: Colors.white,
            onPressed: _saving ? null : _add,
            icon: const Icon(Icons.add_rounded),
            label: Text(_saving ? 'Saving…' : 'Add record'),
          )
        : null,
  );
}
