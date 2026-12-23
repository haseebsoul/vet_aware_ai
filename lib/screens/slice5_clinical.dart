import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../design_system/motion.dart' show SkeletonList;
import '../services/firebase_auth_service.dart';
import '../services/local_store.dart';
import '../services/slice5_store.dart';
import 'slice5_screens.dart';

/// Doctor workspace clinical tools: SOAP notes, digital
/// prescriptions and lab requests. Records persist on-device and in
/// users/{uid}/slice5Records. Only `role: 'doctor'` accounts can use
/// these tools; everyone else gets an honest locked screen.
class DoctorClinicalScreen extends StatefulWidget {
  final bool? sampleMode;
  const DoctorClinicalScreen({super.key, this.sampleMode});
  @override
  State<DoctorClinicalScreen> createState() => _DoctorClinicalScreenState();
}

class _DoctorClinicalScreenState extends State<DoctorClinicalScreen> {
  bool? _sampleMode;

  @override
  void initState() {
    super.initState();
    _sampleMode = widget.sampleMode;
    if (_sampleMode == null) _resolveRole();
  }

  Future<void> _resolveRole() async {
    var sample = true;
    final uid = FirebaseAuthService.uid;
    if (uid != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        sample = doc.data()?['role'] != 'doctor';
      } catch (_) {
        sample = true; // never show real records on a failed role check
      }
    }
    if (mounted) setState(() => _sampleMode = sample);
  }

  @override
  Widget build(BuildContext context) {
    final sampleMode = _sampleMode;
    if (sampleMode == null) {
      return const Scaffold(
        backgroundColor: BColors.background,
        body: SafeArea(child: SkeletonList(count: 3)),
      );
    }
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: BColors.background,
        appBar: AppBar(
          backgroundColor: BColors.background,
          title: const Text('Clinical tools'),
          // No tabs in the locked state: they would switch nothing.
          bottom: sampleMode
              ? null
              : const TabBar(
                  tabs: [
                    Tab(icon: Icon(Icons.note_alt_rounded), text: 'SOAP'),
                    Tab(
                      icon: Icon(Icons.receipt_long_rounded),
                      text: 'Prescriptions',
                    ),
                    Tab(
                      icon: Icon(Icons.science_rounded),
                      text: 'Lab requests',
                    ),
                  ],
                ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (sampleMode)
                const Expanded(
                  child: EmptyState(
                    icon: Icons.medical_information_outlined,
                    title: 'Doctor account required',
                    message:
                        'Clinical tools are for registered doctors. '
                        'Sign in with a doctor account to write SOAP '
                        'notes, prescriptions and lab requests for '
                        'your patients.',
                  ),
                )
              else
                Expanded(
                  child: TabBarView(
                    children: [
                      _SoapTab(sampleMode: sampleMode),
                      _PrescriptionTab(sampleMode: sampleMode),
                      _LabTab(sampleMode: sampleMode),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Embeddable version for the doctor dashboard Clinical tab.
class DoctorClinicalTab extends StatelessWidget {
  final bool sampleMode;
  const DoctorClinicalTab({super.key, this.sampleMode = false});
  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Column(
      children: [
        const TabBar(
          tabs: [
            Tab(text: 'SOAP notes'),
            Tab(text: 'Prescriptions'),
            Tab(text: 'Lab requests'),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              _SoapTab(sampleMode: sampleMode),
              _PrescriptionTab(sampleMode: sampleMode),
              _LabTab(sampleMode: sampleMode),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<bool?> _formDialog(
  BuildContext context,
  String title,
  List<Widget> Function(StateSetter setState) fields,
) => showDialog<bool>(
  context: context,
  builder: (dialogContext) => StatefulBuilder(
    builder: (context, setState) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: fields(setState),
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

// ---------------- SOAP ----------------
class _SoapTab extends StatelessWidget {
  final bool sampleMode;
  const _SoapTab({this.sampleMode = false});

  Future<void> _add(BuildContext context) async {
    final patient = TextEditingController();
    final species = TextEditingController(text: 'Dog');
    final s = TextEditingController();
    final o = TextEditingController();
    final a = TextEditingController();
    final p = TextEditingController();
    final ok = await _formDialog(
      context,
      'New SOAP note',
      (_) => [
        PetNameField(controller: patient),
        s5Field(species, 'Species'),
        s5Field(s, 'S — Subjective (owner history)', lines: 2),
        s5Field(o, 'O — Objective (exam findings)', lines: 2),
        s5Field(a, 'A — Assessment', lines: 2),
        s5Field(p, 'P — Plan', lines: 2),
      ],
    );
    if (ok != true || !context.mounted) return;
    if (patient.text.trim().isEmpty) {
      s5Snack(context, 'Enter the patient name.');
      return;
    }
    final record = <String, dynamic>{
      'kind': Slice5Kind.soapNote,
      'patientName': patient.text.trim(),
      'species': species.text.trim(),
      'subjective': s.text.trim(),
      'objective': o.text.trim(),
      'assessment': a.text.trim(),
      'plan': p.text.trim(),
      'doctorName': FirebaseAuthService.displayName,
      'sample': sampleMode,
    };
    record['status'] = ClinicalLogic.soapComplete(record) ? 'final' : 'draft';
    await s5Save(context, record, 'SOAP note saved (${record['status']}).');
  }

  @override
  Widget build(BuildContext context) => S5Loader(
    builder: (context) {
      final notes = Slice5Store.visibleOfKind(
        Slice5Kind.soapNote,
        sampleMode: sampleMode,
      );
      return Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              if (notes.isEmpty)
                const EmptyState(
                  icon: Icons.note_alt_outlined,
                  title: 'No SOAP notes yet',
                  message:
                      'Document a visit as Subjective, Objective, '
                      'Assessment and Plan. Incomplete notes save as '
                      'drafts automatically.',
                )
              else
                for (final n in notes)
                  s5Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${n['patientName']} · ${n['species']}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (n['sample'] == true)
                              const StatusBadge(label: 'ON THIS DEVICE'),
                            const SizedBox(width: 6),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text('${n['status']}'),
                            ),
                            const SizedBox(width: 6),
                            s5SyncChip(n),
                          ],
                        ),
                        for (final (label, key) in [
                          ('S', 'subjective'),
                          ('O', 'objective'),
                          ('A', 'assessment'),
                          ('P', 'plan'),
                        ])
                          if ('${n[key] ?? ''}'.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text('$label: ${n[key]}'),
                            ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              tooltip: 'Copy SOAP note',
                              icon: const Icon(Icons.copy_rounded),
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(
                                    text:
                                        'SOAP — ${n['patientName']}\nS: ${n['subjective']}\nO: ${n['objective']}\nA: ${n['assessment']}\nP: ${n['plan']}',
                                  ),
                                );
                                if (context.mounted) {
                                  s5Snack(context, 'SOAP note copied.');
                                }
                              },
                            ),
                            IconButton(
                              tooltip: 'Delete SOAP note',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => Slice5Store.delete(n),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              heroTag: 'soap-add',
              backgroundColor: BColors.burgundy,
              foregroundColor: Colors.white,
              onPressed: () => _add(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('SOAP note'),
            ),
          ),
        ],
      );
    },
  );
}

// ---------------- Prescriptions ----------------
class _PrescriptionTab extends StatelessWidget {
  final bool sampleMode;
  const _PrescriptionTab({this.sampleMode = false});

  Future<void> _add(BuildContext context) async {
    final patient = TextEditingController();
    final species = TextEditingController(text: 'Dog');
    final notes = TextEditingController();
    final items = <Map<String, dynamic>>[];
    final drug = TextEditingController();
    final dose = TextEditingController();
    final freq = TextEditingController();
    final days = TextEditingController(text: '7');
    final ok = await _formDialog(
      context,
      'New prescription',
      (setState) => [
        PetNameField(controller: patient),
        s5Field(species, 'Species'),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'Add medicine',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 8),
        s5Field(drug, 'Medicine'),
        s5Field(dose, 'Dose', hint: 'e.g. 250 mg tablet'),
        s5Field(freq, 'Frequency', hint: 'e.g. twice daily with food'),
        s5Field(days, 'Duration (days)', keyboard: TextInputType.number),
        OutlinedButton.icon(
          onPressed: () {
            final item = <String, dynamic>{
              'drug': drug.text.trim(),
              'dose': dose.text.trim(),
              'frequency': freq.text.trim(),
              'days': int.tryParse(days.text) ?? 0,
            };
            final error = ClinicalLogic.validatePrescriptionItem(item);
            if (error != null) {
              s5Snack(context, error);
              return;
            }
            setState(() {
              items.add(item);
              drug.clear();
              dose.clear();
              freq.clear();
            });
          },
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text('Add medicine to prescription'),
        ),
        for (final i in items)
          ListTile(
            dense: true,
            leading: const Icon(Icons.medication_rounded),
            title: Text('${i['drug']} ${i['dose']}'),
            subtitle: Text('${i['frequency']} · ${i['days']} days'),
          ),
        const SizedBox(height: 8),
        s5Field(notes, 'Notes for owner', lines: 2),
      ],
    );
    if (ok != true || !context.mounted) return;
    // Allow a single medicine typed but not explicitly added.
    if (items.isEmpty && drug.text.trim().isNotEmpty) {
      final item = <String, dynamic>{
        'drug': drug.text.trim(),
        'dose': dose.text.trim(),
        'frequency': freq.text.trim(),
        'days': int.tryParse(days.text) ?? 0,
      };
      final error = ClinicalLogic.validatePrescriptionItem(item);
      if (error != null) {
        s5Snack(context, error);
        return;
      }
      items.add(item);
    }
    if (patient.text.trim().isEmpty) {
      s5Snack(context, 'Enter the patient name.');
      return;
    }
    if (items.isEmpty) {
      s5Snack(context, 'Add at least one medicine.');
      return;
    }
    await s5Save(context, {
      'kind': Slice5Kind.prescription,
      'patientName': patient.text.trim(),
      'species': species.text.trim(),
      'items': items,
      'notes': notes.text.trim(),
      'doctorName': FirebaseAuthService.displayName,
      'sample': sampleMode,
    }, 'Prescription saved.');
  }

  @override
  Widget build(BuildContext context) => S5Loader(
    builder: (context) {
      final rxs = Slice5Store.visibleOfKind(
        Slice5Kind.prescription,
        sampleMode: sampleMode,
      );
      return Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              if (rxs.isEmpty)
                const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No prescriptions yet',
                  message:
                      'Create a digital prescription with medicine, '
                      'dose, frequency and duration, then copy it to '
                      'share with the owner.',
                )
              else
                for (final rx in rxs)
                  s5Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${rx['patientName']} · ${rx['species']}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (rx['sample'] == true)
                              const StatusBadge(label: 'ON THIS DEVICE'),
                            const SizedBox(width: 6),
                            s5SyncChip(rx),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ClinicalLogic.prescriptionText(rx),
                          style: const TextStyle(height: 1.45),
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(
                                    text: ClinicalLogic.prescriptionText(rx),
                                  ),
                                );
                                if (context.mounted) {
                                  s5Snack(context, 'Prescription copied.');
                                }
                              },
                              icon: const Icon(Icons.copy_rounded, size: 16),
                              label: const Text('Copy to share'),
                            ),
                            IconButton(
                              tooltip: 'Delete prescription',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => Slice5Store.delete(rx),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              heroTag: 'rx-add',
              backgroundColor: BColors.burgundy,
              foregroundColor: Colors.white,
              onPressed: () => _add(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Prescription'),
            ),
          ),
        ],
      );
    },
  );
}

// ---------------- Lab requests ----------------
class _LabTab extends StatelessWidget {
  final bool sampleMode;
  const _LabTab({this.sampleMode = false});
  static const _tests = [
    'CBC (complete blood count)',
    'Blood chemistry panel',
    'Urinalysis',
    'Faecal examination',
    'Skin scraping / cytology',
    'X-ray',
    'Ultrasound',
    'Culture & sensitivity',
  ];

  Future<void> _add(BuildContext context) async {
    final patient = TextEditingController();
    final notes = TextEditingController();
    final selected = <String>{};
    var priority = 'routine';
    final ok = await _formDialog(
      context,
      'New lab request',
      (setState) => [
        PetNameField(controller: patient),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final t in _tests)
              FilterChip(
                label: Text(t),
                selected: selected.contains(t),
                onSelected: (v) =>
                    setState(() => v ? selected.add(t) : selected.remove(t)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final p in ['routine', 'urgent'])
              FilterPill(
                label: p,
                selected: priority == p,
                onTap: () => setState(() => priority = p),
              ),
          ],
        ),
        const SizedBox(height: 12),
        s5Field(notes, 'Clinical notes', lines: 2),
      ],
    );
    if (ok != true || !context.mounted) return;
    if (patient.text.trim().isEmpty) {
      s5Snack(context, 'Enter the patient name.');
      return;
    }
    if (selected.isEmpty) {
      s5Snack(context, 'Select at least one test.');
      return;
    }
    await s5Save(context, {
      'kind': Slice5Kind.labRequest,
      'patientName': patient.text.trim(),
      'tests': selected.toList(),
      'priority': priority,
      'notes': notes.text.trim(),
      'status': 'requested',
      'result': '',
      'doctorName': FirebaseAuthService.displayName,
      'sample': sampleMode,
    }, 'Lab request saved.');
  }

  Future<void> _addResult(BuildContext context, Slice5Record lab) async {
    final result = TextEditingController(text: '${lab['result'] ?? ''}');
    final ok = await _formDialog(
      context,
      'Lab result',
      (_) => [s5Field(result, 'Result summary', lines: 4)],
    );
    if (ok != true || !context.mounted) return;
    lab['result'] = result.text.trim();
    lab['status'] = 'resultReady';
    await s5Save(context, lab, 'Result saved.');
  }

  @override
  Widget build(BuildContext context) => S5Loader(
    builder: (context) {
      final labs = Slice5Store.visibleOfKind(
        Slice5Kind.labRequest,
        sampleMode: sampleMode,
      );
      return Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              if (labs.isEmpty)
                const EmptyState(
                  icon: Icons.science_outlined,
                  title: 'No lab requests yet',
                  message:
                      'Request bloodwork, imaging or other tests and '
                      'track them from requested to reviewed.',
                )
              else
                for (final lab in labs)
                  s5Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${lab['patientName']}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (lab['priority'] == 'urgent')
                              const StatusBadge(label: 'URGENT'),
                            const SizedBox(width: 6),
                            if (lab['sample'] == true)
                              const StatusBadge(label: 'ON THIS DEVICE'),
                            const SizedBox(width: 6),
                            s5SyncChip(lab),
                          ],
                        ),
                        Text(
                          '${(lab['tests'] as List? ?? const []).join(', ')}\nStatus: ${lab['status']}',
                          style: const TextStyle(
                            color: BColors.muted,
                            height: 1.45,
                          ),
                        ),
                        if ('${lab['result'] ?? ''}'.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('Result: ${lab['result']}'),
                          ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            if (lab['status'] != 'reviewed')
                              OutlinedButton.icon(
                                onPressed: () async {
                                  lab['status'] = ClinicalLogic.nextLabStatus(
                                    '${lab['status']}',
                                  );
                                  await s5Save(
                                    context,
                                    lab,
                                    'Status: ${lab['status']}.',
                                  );
                                },
                                icon: const Icon(
                                  Icons.next_plan_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  'Move to ${ClinicalLogic.nextLabStatus('${lab['status']}')}',
                                ),
                              ),
                            OutlinedButton.icon(
                              onPressed: () => _addResult(context, lab),
                              icon: const Icon(
                                Icons.assignment_rounded,
                                size: 16,
                              ),
                              label: const Text('Enter result'),
                            ),
                            IconButton(
                              tooltip: 'Delete lab request',
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => Slice5Store.delete(lab),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
            ],
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              heroTag: 'lab-add',
              backgroundColor: BColors.burgundy,
              foregroundColor: Colors.white,
              onPressed: () => _add(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Lab request'),
            ),
          ),
        ],
      );
    },
  );
}

// ---------------- Doctor credential upload ----------------
/// Upload a credential image (degree / licence). Stores metadata +
/// a compressed thumbnail (base64, size-capped) in Slice5Store and
/// mirrors metadata to users/{uid} for admin verification. The
/// `verified` flag is never touched here — only an admin verifies.
class CredentialUploadCard extends StatefulWidget {
  final bool sampleMode;
  const CredentialUploadCard({super.key, this.sampleMode = false});
  @override
  State<CredentialUploadCard> createState() => _CredentialUploadCardState();
}

class _CredentialUploadCardState extends State<CredentialUploadCard> {
  bool _busy = false;

  Future<void> _pick() async {
    setState(() => _busy = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 60,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final encoded = base64Encode(bytes);
      final record = <String, dynamic>{
        'kind': Slice5Kind.credential,
        'fileName': picked.name,
        'mimeType': picked.mimeType ?? 'image/jpeg',
        'sizeBytes': bytes.length,
        'uploadedAtIso': DateTime.now().toUtc().toIso8601String(),
        'status': 'pendingVerification',
        'sample': widget.sampleMode,
        // Thumbnail only when it fits the Firestore safety cap.
        'imageBase64': encoded.length <= 700000 ? encoded : null,
        'thumbnailStored': encoded.length <= 700000,
      };
      if (mounted) {
        await s5Save(
          context,
          record,
          'Credential uploaded — pending admin verification.',
        );
      }
      final uid = FirebaseAuthService.uid;
      if (!widget.sampleMode && uid != null) {
        try {
          await FirebaseFirestore.instance.collection('users').doc(uid).set({
            'credentialFileName': picked.name,
            'credentialStatus': 'pendingVerification',
            'credentialUploadedAt': record['uploadedAtIso'],
          }, SetOptions(merge: true));
        } catch (_) {
          /* slice5 copy already saved */
        }
      }
    } catch (_) {
      if (mounted) s5Snack(context, 'Could not pick that image.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => S5Loader(
    builder: (context) {
      final creds = Slice5Store.visibleOfKind(
        Slice5Kind.credential,
        sampleMode: widget.sampleMode,
      );
      return s5Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.badge_rounded, color: BColors.burgundy),
                SizedBox(width: 8),
                Text(
                  'Credentials',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              widget.sampleMode
                  ? 'Uploads stay on this device and are not sent '
                        'for verification until you use a doctor '
                        'account.'
                  : 'Upload your degree/licence image. An admin '
                        'reviews it before your profile shows as '
                        'verified — uploading alone never verifies you.',
              style: const TextStyle(color: BColors.muted, height: 1.45),
            ),
            for (final c in creds) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (c['imageBase64'] != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        base64Decode('${c['imageBase64']}'),
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.broken_image_rounded),
                      ),
                    )
                  else
                    const Icon(Icons.image_outlined, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${c['fileName']}\n${c['mimeType']} · '
                      '${(((c['sizeBytes'] as num?) ?? 0) / 1024).toStringAsFixed(0)} KB · '
                      '${c['status']}'
                      '${c['thumbnailStored'] == true ? '' : ' · metadata only (image too large to store)'}',
                      style: const TextStyle(height: 1.4),
                    ),
                  ),
                  s5SyncChip(c),
                  IconButton(
                    tooltip: 'Remove credential',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => Slice5Store.delete(c),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            s5Primary(
              _busy ? 'Uploading…' : 'Upload credential image',
              _busy ? null : _pick,
              icon: Icons.upload_file_rounded,
            ),
          ],
        ),
      );
    },
  );
}
