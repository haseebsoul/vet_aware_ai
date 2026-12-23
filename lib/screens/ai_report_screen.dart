import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/registered_doctor.dart';
import '../services/doctor_repository.dart';
import '../models/pet.dart';
import '../services/ai_chat_repository.dart';
import '../services/ai_provider.dart';
import '../services/health_check_service.dart';
import '../services/report_pdf.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_snack.dart';
import 'shared_reports_screen.dart';

/// Generates a care report from an AI conversation: review, copy,
/// manual-PDF export (bytes generated on device; see report_pdf.dart for
/// why no pdf/printing dependency), and sharing to a doctor through
/// Firestore `sharedReports` after explicit consent.
class AiReportScreen extends StatefulWidget {
  final AiConversation conversation;
  final Pet? pet;
  final AiChatRepository repository;

  const AiReportScreen({
    super.key,
    required this.conversation,
    required this.repository,
    this.pet,
  });

  /// Plain-text report body — also what lands in the PDF.
  static String buildReportText(AiConversation conversation, Pet? pet) {
    final buffer = StringBuffer()
      ..writeln('VetAware AI care report')
      ..writeln('Generated: ${DateTime.now().toLocal()}')
      ..writeln(
        conversation.guidedTriage
            ? 'Source: guided triage (rule-based fallback, no AI model) — '
                  'rule-based guidance, not a diagnosis.'
            : 'Source: VetAware AI assistant conversation.',
      );
    if (pet != null) {
      buffer
        ..writeln()
        ..writeln('Pet: ${AiContextBuilder.petSummary(pet)}');
      if (pet.vaccinationRecords.isNotEmpty) {
        buffer.writeln('Vaccination records:');
        for (final record in pet.vaccinationRecords) {
          buffer.writeln(
            '- ${record.name}'
            '${record.date != null ? ' on ${record.date!.toLocal().toString().split(' ').first}' : ''}'
            '${record.nextDue != null ? ', next due ${record.nextDue!.toLocal().toString().split(' ').first}' : ''}'
            '${record.clinic.isNotEmpty ? ' at ${record.clinic}' : ''}',
          );
        }
      }
    } else if (conversation.petName != null) {
      buffer.writeln('\nPet: ${conversation.petName}');
    }
    buffer
      ..writeln()
      ..writeln('Conversation summary:');
    for (final message in conversation.messages) {
      buffer
        ..writeln()
        ..writeln(message.role == 'user' ? 'Owner:' : 'VetAware AI:')
        ..writeln(message.text);
    }
    buffer
      ..writeln()
      ..writeln(HealthCheckService.disclaimer);
    return buffer.toString();
  }

  @override
  State<AiReportScreen> createState() => _AiReportScreenState();
}

class _AiReportScreenState extends State<AiReportScreen> {
  late final String _reportText = AiReportScreen.buildReportText(
    widget.conversation,
    widget.pet,
  );
  late final Uint8List _pdfBytes = ReportPdf.build(
    title: widget.conversation.title,
    body: _reportText,
  );
  bool _sharing = false;
  bool _savingDraft = false;
  String? _draftId;
  String _statusLabel = 'Draft (not saved yet)';

  Future<void> _shareWithDoctor() async {
    List<RegisteredDoctor> registered = const [];
    try {
      registered = await DoctorRepository.fetchRegistered();
    } catch (_) {
      registered = const [];
    }
    if (!mounted) return;
    final doctorName = TextEditingController();
    final doctorUid = TextEditingController();
    var consent = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Share report with a doctor'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'The report text and PDF will be saved to VetAware\'s '
                  'shared reports for the doctor you name. Only share with '
                  'a veterinarian you trust.',
                ),
                const SizedBox(height: 14),
                if (registered.isEmpty)
                  const Text(
                    'No doctor is registered on VetAware yet. Enter '
                    'your veterinarian\'s name and VetAware user ID '
                    'below, or copy the report to share with their '
                    'clinic directly.',
                  )
                else
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Doctor registered on VetAware',
                    ),
                    items: [
                      for (final doctor in registered)
                        DropdownMenuItem(
                          value: doctor.id,
                          child: Text(doctor.name),
                        ),
                    ],
                    onChanged: (value) {
                      final match = registered
                          .where((d) => d.id == value)
                          .firstOrNull;
                      if (match != null) {
                        doctorName.text = match.name;
                        doctorUid.text = match.id;
                      }
                    },
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: doctorName,
                  decoration: const InputDecoration(
                    labelText: 'Doctor name',
                    hintText: 'e.g. Dr. Ayesha Khan',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: doctorUid,
                  decoration: const InputDecoration(
                    labelText: 'Doctor VetAware user ID (optional)',
                    hintText: 'Needed for the doctor to open it in-app',
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: consent,
                  onChanged: (value) =>
                      setDialogState(() => consent = value ?? false),
                  title: const Text(
                    'I consent to sharing this report, including my pet\'s '
                    'details, with this doctor.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: consent
                  ? () => Navigator.of(dialogContext).pop(true)
                  : null,
              child: const Text('Share report'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    if (doctorName.text.trim().isEmpty && doctorUid.text.trim().isEmpty) {
      showAppSnack(context, 'Name the doctor (or enter their user ID) first.');
      return;
    }
    setState(() => _sharing = true);
    try {
      final id = await widget.repository.shareReport(
        title: widget.conversation.title,
        reportText: _reportText,
        pdfBase64: base64Encode(_pdfBytes),
        petName: widget.pet?.name ?? widget.conversation.petName,
        doctorUid: doctorUid.text.trim().isEmpty ? null : doctorUid.text.trim(),
        doctorName: doctorName.text.trim().isEmpty
            ? null
            : doctorName.text.trim(),
        draftId: _draftId,
      );
      if (mounted) setState(() => _statusLabel = 'Sent');
      if (mounted) {
        showAppSnack(
          context,
          doctorUid.text.trim().isEmpty
              ? 'Report shared (ref $id). Without the doctor\'s user ID '
                    'they cannot open it in-app yet — share the copied text '
                    'or PDF with their clinic directly.'
              : 'Report shared with your doctor (ref $id).',
        );
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = (_pdfBytes.length / 1024).toStringAsFixed(1);
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Care report')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.conversation.title,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                widget.conversation.guidedTriage
                    ? 'From guided triage (rule-based fallback, no AI model).'
                    : 'From your VetAware AI conversation.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: SelectableText(
                    _reportText,
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 13.5,
                      height: 1.55,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.accentSoft,
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.picture_as_pdf_rounded,
                      color: context.accentDeep,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'PDF generated on this device ($kb KB). It is '
                        'attached automatically when you share the report '
                        'with a doctor below.',
                        style: TextStyle(
                          color: context.accentDeep,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.chipFill,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                ),
                child: Text(
                  'Workflow status: $_statusLabel · '
                  'Draft → Sent → Viewed → Accepted → In Review → '
                  'Completed → Closed',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              AppButton(
                label: 'Share with a doctor',
                icon: Icons.medical_services_rounded,
                isLoading: _sharing,
                onPressed: _sharing ? null : _shareWithDoctor,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.drafts_rounded),
                label: Text(_draftId == null ? 'Save as draft' : 'Draft saved'),
                onPressed: _savingDraft || _draftId != null
                    ? null
                    : () async {
                        final messengerContext = context;
                        setState(() => _savingDraft = true);
                        try {
                          final id = await widget.repository.saveDraftReport(
                            title: widget.conversation.title,
                            reportText: _reportText,
                            pdfBase64: base64Encode(_pdfBytes),
                            petName:
                                widget.pet?.name ?? widget.conversation.petName,
                          );
                          if (mounted) {
                            setState(() {
                              _draftId = id;
                              _statusLabel = 'Draft';
                            });
                          }
                          if (messengerContext.mounted) {
                            showAppSnack(
                              messengerContext,
                              'Draft saved. Share it when you are ready — '
                              'it will move to Sent.',
                            );
                          }
                        } catch (e) {
                          if (messengerContext.mounted) {
                            showAppSnack(messengerContext, e.toString());
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _savingDraft = false);
                          }
                        }
                      },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.track_changes_rounded),
                label: const Text('Track shared reports'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        SharedReportsScreen(repository: widget.repository),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.copy_rounded),
                label: const Text('Copy report text'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: _reportText));
                  if (context.mounted) {
                    showAppSnack(context, 'Report copied to clipboard.');
                  }
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: const Text('Copy PDF (base64)'),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: base64Encode(_pdfBytes)),
                  );
                  if (context.mounted) {
                    showAppSnack(
                      context,
                      'PDF copied as base64 — saving/sharing a PDF file '
                      'directly needs a share plugin that is not bundled yet.',
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
