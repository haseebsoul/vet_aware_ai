import 'package:material_ui/material_ui.dart';

import '../services/doctor_workspace_service.dart';
import '../services/local_store.dart';

/// Consultations, follow-ups and availability for the doctor
/// dashboard (the three audit FAIL sections).
///
/// Real mode reads/writes Firestore scoped by the doctor's uid
/// (`consultations` / `followUps` where doctorId == uid, availability
/// on `users/{uid}` + `doctors/{uid}`). On-device mode uses the
/// on-device [SampleDoctorWorkspace] only — sample records are
/// labelled and never written to Firestore.

void _snack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Widget _card(Widget child) => Card(
  margin: const EdgeInsets.only(bottom: 12),
  color: BColors.surface,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
    side: const BorderSide(color: BColors.border),
  ),
  child: Padding(padding: const EdgeInsets.all(16), child: child),
);

Widget _statusChip(String label, {bool alert = false}) => Chip(
  visualDensity: VisualDensity.compact,
  label: Text(label, style: const TextStyle(fontSize: 11)),
  backgroundColor: alert ? BColors.warningSoft : BColors.successSoft,
  side: BorderSide.none,
);

InputDecoration _dec(String label) => InputDecoration(
  labelText: label,
  filled: true,
  fillColor: BColors.surface,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: BColors.border),
  ),
);

// ---------------- shared dialogs ----------------

/// Mode picker + create/start a consultation for a confirmed case.
/// Returns true when a consultation was created.
Future<bool> startConsultationFlow(
  BuildContext context, {
  required DoctorRecord appointment,
  required bool sampleMode,
  required String? doctorUid,
}) async {
  var mode = 'inPerson';
  var startNow = true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text('Consultation — ${appointment['petName']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${appointment['dateIso']} · ${appointment['slot']} · '
              '${appointment['petSpecies']}'
              '${sampleMode ? '\nSaved on this device only.' : ''}',
              style: const TextStyle(color: BColors.muted, height: 1.4),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                for (final m in ConsultationLogic.modes)
                  ChoiceChip(
                    label: Text(ConsultationLogic.modeLabels[m]!),
                    selected: mode == m,
                    onSelected: (_) => setState(() => mode = m),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Start now'),
              subtitle: const Text('Off = schedule it for the booked slot'),
              value: startNow,
              onChanged: (v) => setState(() => startNow = v),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(startNow ? 'Start consultation' : 'Schedule'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return false;
  final record = ConsultationLogic.fromAppointment(
    appointment,
    doctorId: doctorUid ?? '${appointment['doctorId']}',
    mode: mode,
    startNow: startNow,
  );
  final error = ConsultationLogic.validate(
    petName: '${record['petName']}',
    mode: mode,
    dateIso: '${record['scheduledDateIso']}',
  );
  if (error != null) {
    _snack(context, error);
    return false;
  }
  try {
    if (sampleMode) {
      await SampleDoctorWorkspace.setConsultationStatus(
        'sample-consult-${appointment['id']}',
        '${record['status']}',
      );
    } else {
      await DoctorWorkspaceService.createConsultation(record);
    }
  } catch (_) {
    if (context.mounted) {
      _snack(context, 'Could not save the consultation — try again.');
    }
    return false;
  }
  if (context.mounted) {
    _snack(
      context,
      startNow
          ? 'Consultation started for ${record['petName']}.'
          : 'Consultation scheduled for ${record['petName']}.',
    );
  }
  return true;
}

/// Create a follow-up (Firestore, or on-device only).
/// [fromCase] pre-fills patient/owner/appointment linkage.
Future<bool> showFollowUpDialog(
  BuildContext context, {
  required bool sampleMode,
  required String? doctorUid,
  DoctorRecord? fromCase,
  String consultationId = '',
  List<DoctorRecord> cases = const [],
}) async {
  final patient = TextEditingController(text: '${fromCase?['petName'] ?? ''}');
  final reason = TextEditingController();
  final notes = TextEditingController();
  var due = DateTime.now().add(const Duration(days: 7));
  DoctorRecord? linked = fromCase;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: const Text('Schedule follow-up'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sampleMode)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: SampleBanner(
                    text: 'Follow-up saved on this device only.',
                  ),
                ),
              TextField(controller: patient, decoration: _dec('Patient name')),
              if (cases.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in cases.take(6))
                      ActionChip(
                        label: Text('${c['petName']}'),
                        onPressed: () => setState(() {
                          linked = c;
                          patient.text = '${c['petName']}';
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: reason,
                decoration: _dec('Follow-up for (e.g. skin recheck)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notes,
                maxLines: 2,
                decoration: _dec('Notes (optional)'),
              ),
              const SizedBox(height: 14),
              const Text('Due', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final days in [3, 7, 14, 30])
                    ChoiceChip(
                      label: Text('In $days days'),
                      selected:
                          isoDate(due) ==
                          isoDate(DateTime.now().add(Duration(days: days))),
                      onSelected: (_) => setState(
                        () => due = DateTime.now().add(Duration(days: days)),
                      ),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: Text(isoDate(due)),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: due,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 30),
                        ),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => due = picked);
                    },
                  ),
                ],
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
            style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save follow-up'),
          ),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return false;
  final error = FollowUpLogic.validate(
    petName: patient.text,
    reason: reason.text,
    dueDateIso: isoDate(due),
  );
  if (error != null) {
    _snack(context, error);
    return false;
  }
  final record = FollowUpLogic.build(
    doctorId: doctorUid ?? '${linked?['doctorId'] ?? 'sample'}',
    petName: patient.text,
    petSpecies: '${linked?['petSpecies'] ?? ''}',
    ownerUid: '${linked?['ownerUid'] ?? ''}',
    appointmentId: '${linked?['id'] ?? ''}',
    consultationId: consultationId,
    reason: reason.text,
    dueDateIso: isoDate(due),
    notes: notes.text,
    sample: sampleMode,
  );
  try {
    if (sampleMode) {
      await SampleDoctorWorkspace.addFollowUp(record);
    } else {
      await DoctorWorkspaceService.createFollowUp(record);
    }
  } catch (_) {
    if (context.mounted) {
      _snack(context, 'Could not save the follow-up — try again.');
    }
    return false;
  }
  if (context.mounted) {
    _snack(context, 'Follow-up for ${record['petName']} due ${isoDate(due)}.');
  }
  return true;
}

// ---------------- Consultations tab ----------------

class ConsultationsTab extends StatefulWidget {
  final bool sampleMode;
  final String? doctorUid;
  final List<DoctorRecord> cases;
  final VoidCallback onOpenCases;

  /// Called after a consultation completes so the dashboard can mark
  /// the linked appointment completed (real or sample).
  final Future<void> Function(DoctorRecord consultation) onConsultCompleted;

  const ConsultationsTab({
    super.key,
    required this.sampleMode,
    required this.doctorUid,
    required this.cases,
    required this.onOpenCases,
    required this.onConsultCompleted,
  });

  @override
  State<ConsultationsTab> createState() => _ConsultationsTabState();
}

class _ConsultationsTabState extends State<ConsultationsTab> {
  int _reload = 0;

  Future<void> _transition(DoctorRecord consult, String to) async {
    String? outcome;
    String? notes;
    if (to == 'completed') {
      final outcomeCtrl = TextEditingController();
      final notesCtrl = TextEditingController(
        text: '${consult['notes'] ?? ''}',
      );
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Complete consultation — ${consult['petName']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: outcomeCtrl,
                decoration: _dec('Outcome (e.g. vaccinated, stable)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: _dec('Consultation notes'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Complete'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      outcome = outcomeCtrl.text;
      notes = notesCtrl.text;
    }
    try {
      final fields = ConsultationLogic.transitionFields(
        consult,
        to,
        outcome: outcome,
        notes: notes,
      );
      if (widget.sampleMode) {
        await SampleDoctorWorkspace.setConsultationStatus(
          '${consult['id']}',
          to,
        );
      } else {
        await DoctorWorkspaceService.updateConsultation(
          '${consult['id']}',
          fields,
        );
      }
    } catch (_) {
      if (mounted) _snack(context, 'Could not update — check connection.');
      return;
    }
    if (!mounted) return;
    setState(() => _reload++);
    _snack(
      context,
      'Consultation ${ConsultationLogic.statusLabels[to]?.toLowerCase()}.',
    );
    if (to == 'completed') {
      await widget.onConsultCompleted({...consult, 'status': to});
      if (!mounted) return;
      final wantsFollowUp = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Schedule a follow-up?'),
          content: Text(
            'Book a recheck for ${consult['petName']} so it lands in '
            'your Follow-ups list with a due date.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: BColors.burgundy),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Schedule follow-up'),
            ),
          ],
        ),
      );
      if (wantsFollowUp == true && mounted) {
        await showFollowUpDialog(
          context,
          sampleMode: widget.sampleMode,
          doctorUid: widget.doctorUid,
          fromCase: {
            'id': consult['appointmentId'],
            'petName': consult['petName'],
            'petSpecies': consult['petSpecies'],
            'ownerUid': consult['ownerUid'],
            'doctorId': consult['doctorId'],
          },
          consultationId: '${consult['id']}',
        );
      }
    }
  }

  Widget _consultCard(DoctorRecord c) {
    final status = '${c['status'] ?? 'scheduled'}';
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${c['petName']} · ${c['petSpecies']}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (c['sample'] == true || widget.sampleMode)
                const StatusBadge(label: 'ON THIS DEVICE'),
              const SizedBox(width: 6),
              _statusChip(
                ConsultationLogic.statusLabels[status] ?? status,
                alert: status == 'noShow' || status == 'cancelled',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${ConsultationLogic.modeLabels[c['mode']] ?? c['mode']} · '
            '${c['scheduledDateIso']} ${c['slot']}'
            '${'${c['reason'] ?? ''}'.isEmpty ? '' : '\n${c['reason']}'}'
            '${'${c['outcome'] ?? ''}'.isEmpty ? '' : '\nOutcome: ${c['outcome']}'}'
            '${'${c['notes'] ?? ''}'.isEmpty ? '' : '\nNotes: ${c['notes']}'}',
            style: const TextStyle(color: BColors.muted, height: 1.45),
          ),
          if (ConsultationLogic.isActive(c)) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                if (status == 'scheduled')
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: BColors.burgundy,
                    ),
                    onPressed: () => _transition(c, 'inProgress'),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Start'),
                  ),
                if (status == 'inProgress')
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: BColors.burgundy,
                    ),
                    onPressed: () => _transition(c, 'completed'),
                    icon: const Icon(Icons.task_alt_rounded, size: 18),
                    label: const Text('Complete'),
                  ),
                if (status == 'scheduled')
                  OutlinedButton(
                    onPressed: () => _transition(c, 'noShow'),
                    child: const Text('No-show'),
                  ),
                TextButton(
                  onPressed: () => _transition(c, 'cancelled'),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _list(List<DoctorRecord> consults) {
    final startable = widget.cases
        .where(
          (c) =>
              c['status'] == 'confirmed' &&
              !consults.any(
                (x) =>
                    x['appointmentId'] == c['id'] &&
                    ConsultationLogic.isActive(x),
              ),
        )
        .toList();
    if (consults.isEmpty && startable.isEmpty) {
      return EmptyState(
        icon: Icons.medical_services_outlined,
        title: 'No consultations yet',
        message:
            'Confirm an appointment in Cases, then start its '
            'consultation here — in person, telehealth or by phone. '
            'Completing one can schedule the follow-up straight away.',
        actionLabel: 'Open cases',
        onAction: widget.onOpenCases,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
      children: [
        if (startable.isNotEmpty) ...[
          const Text(
            'Ready to consult',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final c in startable)
            _card(
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${c['petName']} · ${c['dateIso']} ${c['slot']}\n'
                      '${c['reason'] ?? ''}',
                      style: const TextStyle(height: 1.4),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: BColors.burgundy,
                    ),
                    onPressed: () async {
                      final created = await startConsultationFlow(
                        context,
                        appointment: c,
                        sampleMode: widget.sampleMode,
                        doctorUid: widget.doctorUid,
                      );
                      if (created && mounted) setState(() => _reload++);
                    },
                    child: const Text('Consult'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
        ],
        if (consults.isNotEmpty) ...[
          const Text(
            'Consultations',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          for (final c in consults) _consultCard(c),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sampleMode) {
      return FutureBuilder<List<DoctorRecord>>(
        key: ValueKey(_reload),
        future: SampleDoctorWorkspace.consultations(widget.cases),
        builder: (context, snap) => _list(snap.data ?? const <DoctorRecord>[]),
      );
    }
    final uid = widget.doctorUid;
    if (uid == null) {
      return const EmptyState(
        icon: Icons.lock_outline_rounded,
        title: 'Sign in as a doctor',
        message: 'Consultations are tied to your doctor account.',
      );
    }
    return StreamBuilder<List<DoctorRecord>>(
      stream: DoctorWorkspaceService.consultations(uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Consultations unavailable',
            message:
                'Could not load consultations from the cloud. '
                'Check your connection and reopen this tab.',
          );
        }
        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: BColors.burgundy),
          );
        }
        return _list(snap.data!);
      },
    );
  }
}

// ---------------- Follow-ups tab ----------------

class FollowUpsTab extends StatefulWidget {
  final bool sampleMode;
  final String? doctorUid;
  final List<DoctorRecord> cases;
  const FollowUpsTab({
    super.key,
    required this.sampleMode,
    required this.doctorUid,
    required this.cases,
  });
  @override
  State<FollowUpsTab> createState() => _FollowUpsTabState();
}

class _FollowUpsTabState extends State<FollowUpsTab> {
  int _reload = 0;

  Future<void> _update(DoctorRecord f, Map<String, dynamic> fields) async {
    try {
      if (widget.sampleMode) {
        await SampleDoctorWorkspace.updateFollowUp('${f['id']}', fields);
      } else {
        await DoctorWorkspaceService.updateFollowUp('${f['id']}', fields);
      }
    } catch (_) {
      if (mounted) _snack(context, 'Could not update — check connection.');
      return;
    }
    if (mounted) setState(() => _reload++);
  }

  Future<void> _reschedule(DoctorRecord f) async {
    final current = parseIsoDate(f['dueDateIso']) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(DateTime.now()) ? DateTime.now() : current,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    await _update(f, {'dueDateIso': isoDate(picked), 'status': 'pending'});
    if (mounted) _snack(context, 'Follow-up moved to ${isoDate(picked)}.');
  }

  Widget _followUpCard(DoctorRecord f) {
    final bucket = FollowUpLogic.bucket(f, DateTime.now());
    final open = FollowUpLogic.isOpen(f);
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${f['petName']}'
                  '${'${f['petSpecies'] ?? ''}'.isEmpty ? '' : ' · ${f['petSpecies']}'}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (f['sample'] == true || widget.sampleMode)
                const StatusBadge(label: 'ON THIS DEVICE'),
              const SizedBox(width: 6),
              _statusChip(switch (bucket) {
                'overdue' => 'Overdue · ${f['dueDateIso']}',
                'today' => 'Due today',
                'upcoming' => 'Due ${f['dueDateIso']}',
                _ =>
                  FollowUpLogic.statusLabels[f['status']] ?? '${f['status']}',
              }, alert: bucket == 'overdue'),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${f['reason']}'
            '${'${f['notes'] ?? ''}'.isEmpty ? '' : '\n${f['notes']}'}',
            style: const TextStyle(color: BColors.muted, height: 1.45),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              if (open) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: BColors.burgundy,
                  ),
                  onPressed: () => _update(f, {
                    'status': 'completed',
                    'completedAtIso': DateTime.now().toUtc().toIso8601String(),
                  }),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Mark done'),
                ),
                if (f['status'] == 'pending')
                  OutlinedButton(
                    onPressed: () => _update(f, {'status': 'scheduled'}),
                    child: const Text('Booked'),
                  ),
                OutlinedButton(
                  onPressed: () => _reschedule(f),
                  child: const Text('Reschedule'),
                ),
                TextButton(
                  onPressed: () => _update(f, {'status': 'cancelled'}),
                  child: const Text('Cancel'),
                ),
              ],
              IconButton(
                tooltip: 'Delete follow-up',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () async {
                  try {
                    if (widget.sampleMode) {
                      await SampleDoctorWorkspace.deleteFollowUp('${f['id']}');
                    } else {
                      await DoctorWorkspaceService.deleteFollowUp('${f['id']}');
                    }
                  } catch (_) {
                    if (mounted) {
                      _snack(context, 'Could not delete — check connection.');
                    }
                    return;
                  }
                  if (mounted) setState(() => _reload++);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _list(List<DoctorRecord> items) {
    final body = items.isEmpty
        ? EmptyState(
            icon: Icons.event_repeat_rounded,
            title: 'No follow-ups yet',
            message:
                'Rechecks you schedule after a consultation or a '
                'completed appointment land here, grouped by overdue, '
                'due today and upcoming — so no patient slips through.',
            actionLabel: 'Schedule a follow-up',
            onAction: _create,
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
            children: [
              for (final (bucket, title) in [
                ('overdue', 'Overdue'),
                ('today', 'Due today'),
                ('upcoming', 'Upcoming'),
                ('done', 'Done & cancelled'),
              ]) ...[
                if (items.any(
                  (f) => FollowUpLogic.bucket(f, DateTime.now()) == bucket,
                )) ...[
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: bucket == 'overdue'
                          ? BColors.warning
                          : BColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final f in items.where(
                    (f) => FollowUpLogic.bucket(f, DateTime.now()) == bucket,
                  ))
                    _followUpCard(f),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          );
    return Stack(
      children: [
        Positioned.fill(child: body),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            heroTag: 'followup-add',
            backgroundColor: BColors.burgundy,
            foregroundColor: Colors.white,
            onPressed: _create,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Follow-up'),
          ),
        ),
      ],
    );
  }

  Future<void> _create() async {
    final created = await showFollowUpDialog(
      context,
      sampleMode: widget.sampleMode,
      doctorUid: widget.doctorUid,
      cases: widget.cases,
    );
    if (created && mounted) setState(() => _reload++);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sampleMode) {
      return FutureBuilder<List<DoctorRecord>>(
        key: ValueKey(_reload),
        future: SampleDoctorWorkspace.followUps(),
        builder: (context, snap) => _list(snap.data ?? const <DoctorRecord>[]),
      );
    }
    final uid = widget.doctorUid;
    if (uid == null) {
      return const EmptyState(
        icon: Icons.lock_outline_rounded,
        title: 'Sign in as a doctor',
        message: 'Follow-ups are tied to your doctor account.',
      );
    }
    return StreamBuilder<List<DoctorRecord>>(
      stream: DoctorWorkspaceService.followUps(uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return const EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Follow-ups unavailable',
            message:
                'Could not load follow-ups from the cloud. '
                'Check your connection and reopen this tab.',
          );
        }
        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: BColors.burgundy),
          );
        }
        return _list(snap.data!);
      },
    );
  }
}

// ---------------- Availability ----------------

/// Real availability editor: working days/hours, slot length, blocked
/// dates and an accepting-bookings switch, persisted to Firestore.
class AvailabilityEditor extends StatefulWidget {
  final String uid;
  final Object? initial;
  const AvailabilityEditor({super.key, required this.uid, this.initial});
  @override
  State<AvailabilityEditor> createState() => _AvailabilityEditorState();
}

class _AvailabilityEditorState extends State<AvailabilityEditor> {
  late DoctorAvailability _availability;
  bool _saving = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _availability = DoctorAvailability.fromMap(widget.initial);
    if (widget.initial == null) {
      DoctorWorkspaceService.loadAvailability(widget.uid).then((loaded) {
        if (mounted && !_dirty) setState(() => _availability = loaded);
      });
    }
  }

  void _change(DoctorAvailability next) => setState(() {
    _availability = next;
    _dirty = true;
  });

  Future<void> _pickTime(int weekday, bool isStart) async {
    final day = _availability.days[weekday]!;
    final current = isStart ? day.start : day.end;
    final parts = current.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 10,
        minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
      ),
    );
    if (picked == null || !mounted) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    final days = {..._availability.days};
    days[weekday] = (
      enabled: day.enabled,
      start: isStart ? value : day.start,
      end: isStart ? day.end : value,
    );
    _change(_availability.copyWith(days: days));
  }

  Future<void> _save() async {
    final error = _availability.validate();
    if (error != null) {
      _snack(context, error);
      return;
    }
    setState(() => _saving = true);
    try {
      await DoctorWorkspaceService.saveAvailability(widget.uid, _availability);
      if (mounted) {
        setState(() => _dirty = false);
        _snack(context, 'Availability saved — ${_availability.summary}.');
      }
    } catch (_) {
      if (mounted) {
        _snack(context, 'Availability could not be saved — try again.');
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final preview = [
      for (var i = 0; i < 7; i++)
        (
          day: today.add(Duration(days: i)),
          slots: _availability.slotsForDate(today.add(Duration(days: i))),
        ),
    ];
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.schedule_rounded, color: BColors.burgundy),
              SizedBox(width: 8),
              Text(
                'Availability',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _availability.summary,
            style: const TextStyle(color: BColors.muted, height: 1.4),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Accepting bookings'),
            subtitle: const Text(
              'Turn off while on leave — your hours stay saved.',
            ),
            value: _availability.acceptingBookings,
            onChanged: (v) =>
                _change(_availability.copyWith(acceptingBookings: v)),
          ),
          const Divider(),
          for (var d = 1; d <= 7; d++) ...[
            Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    DoctorAvailability.dayNames[d - 1],
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Switch(
                  value: _availability.days[d]!.enabled,
                  onChanged: (v) {
                    final days = {..._availability.days};
                    final day = days[d]!;
                    days[d] = (enabled: v, start: day.start, end: day.end);
                    _change(_availability.copyWith(days: days));
                  },
                ),
                if (_availability.days[d]!.enabled) ...[
                  TextButton(
                    onPressed: () => _pickTime(d, true),
                    child: Text(slotLabel(_availability.days[d]!.start)),
                  ),
                  const Text('–'),
                  TextButton(
                    onPressed: () => _pickTime(d, false),
                    child: Text(slotLabel(_availability.days[d]!.end)),
                  ),
                ] else
                  const Text('Closed', style: TextStyle(color: BColors.muted)),
              ],
            ),
          ],
          const SizedBox(height: 8),
          const Text(
            'Slot length',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final minutes in DoctorAvailability.slotChoices)
                ChoiceChip(
                  label: Text('$minutes min'),
                  selected: _availability.slotMinutes == minutes,
                  onSelected: (_) =>
                      _change(_availability.copyWith(slotMinutes: minutes)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Blocked dates (leave, holidays)',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final blocked in _availability.blockedDates)
                InputChip(
                  label: Text(blocked),
                  onDeleted: () => _change(
                    _availability.copyWith(
                      blockedDates: [
                        for (final b in _availability.blockedDates)
                          if (b != blocked) b,
                      ],
                    ),
                  ),
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 16),
                label: const Text('Block a date'),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().add(const Duration(days: 1)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked == null || !mounted) return;
                  final iso = isoDate(picked);
                  if (_availability.blockedDates.contains(iso)) return;
                  _change(
                    _availability.copyWith(
                      blockedDates: [..._availability.blockedDates, iso]
                        ..sort(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Next 7 days',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          for (final p in preview)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${DoctorAvailability.dayNames[p.day.weekday - 1]} '
                '${isoDate(p.day)} — '
                '${p.slots.isEmpty ? 'no slots' : '${p.slots.length} slots (${p.slots.first} – ${p.slots.last})'}',
                style: const TextStyle(color: BColors.muted),
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: BColors.burgundy,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
            ),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_rounded, size: 18),
            label: Text(
              _saving
                  ? 'Saving…'
                  : _dirty
                  ? 'Save availability'
                  : 'Availability saved',
            ),
          ),
        ],
      ),
    );
  }
}
