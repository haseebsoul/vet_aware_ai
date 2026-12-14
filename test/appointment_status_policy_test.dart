import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/services/appointment_status_policy.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);
  test('owners can cancel future requested or confirmed visits only', () {
    expect(AppointmentStatusPolicy.ownerCanCancel('requested', now.add(const Duration(hours: 1)), now), isTrue);
    expect(AppointmentStatusPolicy.ownerCanCancel('confirmed', now.add(const Duration(hours: 1)), now), isTrue);
    expect(AppointmentStatusPolicy.ownerCanCancel('completed', now.add(const Duration(hours: 1)), now), isFalse);
    expect(AppointmentStatusPolicy.ownerCanCancel('confirmed', now, now), isFalse);
  });
  test('provider transitions are finite and past-only for outcomes', () {
    final future = now.add(const Duration(hours: 1));
    final past = now.subtract(const Duration(minutes: 1));
    expect(AppointmentStatusPolicy.providerCanRespond('requested', 'confirmed', future, now), isTrue);
    expect(AppointmentStatusPolicy.providerCanRespond('requested', 'rejected', future, now), isTrue);
    expect(AppointmentStatusPolicy.providerCanRespond('confirmed', 'completed', future, now), isFalse);
    expect(AppointmentStatusPolicy.providerCanRespond('confirmed', 'completed', past, now), isTrue);
    expect(AppointmentStatusPolicy.providerCanRespond('completed', 'requested', future, now), isFalse);
  });
}
