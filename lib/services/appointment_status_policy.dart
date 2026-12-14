class AppointmentStatusPolicy {
  static bool ownerCanCancel(String status, DateTime startAt, DateTime now) =>
      {'requested', 'confirmed'}.contains(status) && startAt.isAfter(now);

  static bool providerCanRespond(String oldStatus, String newStatus, DateTime endAt, DateTime now) {
    if (oldStatus == 'requested') return {'confirmed', 'rejected'}.contains(newStatus);
    if (oldStatus != 'confirmed') return false;
    if (newStatus == 'cancelled_by_vet') return true;
    return {'completed', 'no_show'}.contains(newStatus) && !endAt.isAfter(now);
  }
}
