/// Report sharing workflow:
/// Draft → Sent → Viewed → Accepted → In Review → Completed → Closed
/// (Sent/Viewed may also be Closed early by the owner; Closed is final).
enum ReportStatus {
  draft('Draft'),
  sent('Sent'),
  viewed('Viewed'),
  accepted('Accepted'),
  inReview('In Review'),
  completed('Completed'),
  closed('Closed');

  const ReportStatus(this.label);
  final String label;

  static ReportStatus fromStorage(Object? value) => ReportStatus.values
      .firstWhere((s) => s.name == value, orElse: () => ReportStatus.draft);

  /// Statuses reachable from this one.
  List<ReportStatus> get next => switch (this) {
    ReportStatus.draft => const [ReportStatus.sent, ReportStatus.closed],
    ReportStatus.sent => const [ReportStatus.viewed, ReportStatus.closed],
    ReportStatus.viewed => const [ReportStatus.accepted, ReportStatus.closed],
    ReportStatus.accepted => const [ReportStatus.inReview],
    ReportStatus.inReview => const [ReportStatus.completed],
    ReportStatus.completed => const [ReportStatus.closed],
    ReportStatus.closed => const [],
  };

  bool canTransitionTo(ReportStatus target) => next.contains(target);

  /// Who may perform a transition to [target]: the doctor drives
  /// Viewed/Accepted/In Review/Completed; the owner sends and closes.
  bool get isDoctorAction => switch (this) {
    ReportStatus.viewed ||
    ReportStatus.accepted ||
    ReportStatus.inReview ||
    ReportStatus.completed => true,
    _ => false,
  };
}

class ReportStatusEvent {
  final ReportStatus status;
  final DateTime? at;
  final String byUid;
  const ReportStatusEvent({required this.status, this.at, this.byUid = ''});

  Map<String, dynamic> toMap() => {
    'status': status.name,
    'at': at?.toUtc().toIso8601String(),
    'byUid': byUid,
  };

  factory ReportStatusEvent.fromMap(Map<String, dynamic> map) =>
      ReportStatusEvent(
        status: ReportStatus.fromStorage(map['status']),
        at: DateTime.tryParse(map['at']?.toString() ?? ''),
        byUid: map['byUid']?.toString() ?? '',
      );
}

/// A shared (or draft) care report in Firestore `sharedReports`.
class SharedReport {
  final String id;
  final String ownerUid;
  final String ownerName;
  final String? doctorUid;
  final String? doctorName;
  final String? petName;
  final String title;
  final String reportText;
  final ReportStatus status;
  final List<ReportStatusEvent> statusHistory;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SharedReport({
    required this.id,
    required this.ownerUid,
    this.ownerName = '',
    this.doctorUid,
    this.doctorName,
    this.petName,
    required this.title,
    this.reportText = '',
    this.status = ReportStatus.draft,
    this.statusHistory = const [],
    this.createdAt,
    this.updatedAt,
  });

  bool isOwner(String uid) => ownerUid == uid;
  bool isDoctor(String uid) => doctorUid != null && doctorUid == uid;

  /// Next actions the given user may honestly perform. Owners never get
  /// doctor actions (Viewed/Accepted/…) and vice versa.
  List<ReportStatus> actionsFor(String uid) {
    return status.next.where((target) {
      if (target.isDoctorAction) return isDoctor(uid);
      if (target == ReportStatus.sent) return isOwner(uid);
      if (target == ReportStatus.closed) {
        // Owner may discard a draft; doctor may close once it's shared.
        return isOwner(uid) || (isDoctor(uid) && status != ReportStatus.draft);
      }
      return false;
    }).toList();
  }

  factory SharedReport.fromMap(String id, Map<String, dynamic> map) {
    DateTime? parseDate(Object? value) {
      if (value == null) return null;
      try {
        final dynamic v = value;
        final result = v.toDate();
        if (result is DateTime) return result;
      } catch (_) {}
      return DateTime.tryParse(value.toString());
    }

    final rawHistory = map['statusHistory'];
    return SharedReport(
      id: id,
      ownerUid: map['ownerUid']?.toString() ?? '',
      ownerName: map['ownerName']?.toString() ?? '',
      doctorUid: map['doctorUid']?.toString(),
      doctorName: map['doctorName']?.toString(),
      petName: map['petName']?.toString(),
      title: map['title']?.toString() ?? 'Care report',
      reportText: map['reportText']?.toString() ?? '',
      status: ReportStatus.fromStorage(map['status']),
      statusHistory: rawHistory is List
          ? rawHistory
                .whereType<Map>()
                .map(
                  (e) =>
                      ReportStatusEvent.fromMap(Map<String, dynamic>.from(e)),
                )
                .toList()
          : const [],
      createdAt: parseDate(map['createdAt']),
      updatedAt: parseDate(map['updatedAt']),
    );
  }
}
