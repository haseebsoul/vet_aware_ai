import 'package:material_ui/material_ui.dart';

import '../services/ai_chat_repository.dart';
import '../services/firebase_auth_service.dart';
import '../services/report_workflow.dart';
import '../theme/app_theme.dart';
import '../widgets/app_snack.dart';

/// Shared care reports with their workflow status:
/// Draft → Sent → Viewed → Accepted → In Review → Completed → Closed.
/// Doctor actions are only offered to the doctor the report was shared
/// with; owners send/close. Every transition is recorded in the
/// report's status history and notifies the other party.
class SharedReportsScreen extends StatefulWidget {
  final AiChatRepository? repository;
  const SharedReportsScreen({super.key, this.repository});

  @override
  State<SharedReportsScreen> createState() => _SharedReportsScreenState();
}

class _SharedReportsScreenState extends State<SharedReportsScreen> {
  late final AiChatRepository _repository =
      widget.repository ?? AiChatRepository();
  final Set<String> _busy = {};

  Future<void> _advance(SharedReport report, ReportStatus target) async {
    setState(() => _busy.add(report.id));
    try {
      await _repository.updateReportStatus(report, target);
      if (mounted) {
        showAppSnack(context, 'Report marked ${target.label}.');
      }
    } catch (e) {
      if (mounted) showAppSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy.remove(report.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuthService.uid;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Shared reports')),
      body: uid == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'Sign in to see shared reports.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : StreamBuilder<List<SharedReport>>(
              stream: _repository.watchSharedReports(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        'Could not load reports: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                final reports = snapshot.data ?? const [];
                if (reports.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text(
                        'No reports yet. Generate one from an AI care '
                        'conversation and share it with a doctor.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppTheme.screenPadding),
                  itemCount: reports.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) =>
                      _reportCard(context, reports[i], uid),
                );
              },
            ),
    );
  }

  Widget _reportCard(BuildContext context, SharedReport report, String uid) {
    final actions = report.actionsFor(uid);
    final role = report.isOwner(uid)
        ? 'You sent this'
        : report.isDoctor(uid)
        ? 'Shared with you'
        : '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.title,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (report.petName != null) 'About ${report.petName}',
                          if (report.doctorName != null)
                            'Doctor: ${report.doctorName}',
                          if (role.isNotEmpty) role,
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _statusChip(context, report.status),
              ],
            ),
            const SizedBox(height: 14),
            _workflowTrack(context, report.status),
            if (report.statusHistory.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final event in report.statusHistory)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: context.accent,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        event.status.label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (event.at != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          _dateLabel(event.at!),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final target in actions)
                    FilledButton.tonal(
                      onPressed: _busy.contains(report.id)
                          ? null
                          : () => _advance(report, target),
                      child: Text(
                        target == ReportStatus.sent
                            ? 'Send report'
                            : 'Mark ${target.label}',
                      ),
                    ),
                ],
              ),
            ] else if (report.status != ReportStatus.closed) ...[
              const SizedBox(height: 12),
              Text(
                report.isOwner(uid)
                    ? 'Waiting on the doctor for the next step.'
                    : 'No action needed from you right now.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _statusChip(BuildContext context, ReportStatus status) {
    final (bg, fg) = switch (status) {
      ReportStatus.draft => (AppTheme.chipFill, AppTheme.muted),
      ReportStatus.sent => (AppTheme.warningSoft, AppTheme.warning),
      ReportStatus.viewed => (context.accentSoft, context.accentDeep),
      ReportStatus.accepted => (context.accentSoft, context.accentDeep),
      ReportStatus.inReview => (context.accentSoft, context.accentDeep),
      ReportStatus.completed => (AppTheme.successSoft, AppTheme.success),
      ReportStatus.closed => (AppTheme.chipFill, AppTheme.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: fg,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  /// Draft → … → Closed progress track.
  Widget _workflowTrack(BuildContext context, ReportStatus current) {
    return Row(
      children: [
        for (var i = 0; i < ReportStatus.values.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 3,
                color: i <= current.index ? context.accent : AppTheme.border,
              ),
            ),
          Tooltip(
            message: ReportStatus.values[i].label,
            child: Container(
              width: i == current.index ? 14 : 10,
              height: i == current.index ? 14 : 10,
              decoration: BoxDecoration(
                color: i <= current.index ? context.accent : AppTheme.border,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ],
    );
  }

  static String _dateLabel(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = date.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }
}
