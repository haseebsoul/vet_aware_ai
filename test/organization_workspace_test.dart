import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_aware_ai/services/slice5_store.dart';

void main() {
  group('organization workspace role logic', () {
    test('each organization role has its own operational categories', () {
      expect(RoleLogic.categories['clinic'], ['Appointment', 'Staff', 'Service']);
      expect(RoleLogic.categories['shelter'], ['Animal', 'Adoption', 'Foster']);
      expect(RoleLogic.categories['vendor'], ['Product', 'Order', 'Delivery']);
    });

    test('status progression is role-specific and deterministic', () {
      expect(RoleLogic.nextStatus('clinic', 'scheduled'), 'inProgress');
      expect(RoleLogic.nextStatus('clinic', 'inProgress'), 'done');
      expect(RoleLogic.nextStatus('shelter', 'available'), 'reserved');
      expect(RoleLogic.nextStatus('shelter', 'reserved'), 'adopted');
      expect(RoleLogic.nextStatus('vendor', 'listed'), 'ordered');
      expect(RoleLogic.nextStatus('vendor', 'shipped'), 'delivered');
    });

    test('unknown status safely restarts at the first role status', () {
      expect(RoleLogic.nextStatus('clinic', 'unknown'), 'scheduled');
      expect(RoleLogic.nextStatus('shelter', 'unknown'), 'available');
      expect(RoleLogic.nextStatus('vendor', 'unknown'), 'listed');
    });
  });

  group('organization workspace Firestore rules (static contract)', () {
    final rules = File('firestore.rules')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');

    test('workspace creation requires the signed-in owner and assigned role', () {
      expect(rules, contains('match /organizationWorkspaces/{ownerUid}'));
      expect(rules, contains('allow create: if isSelf(ownerUid)'));
      expect(rules, contains('request.resource.data.ownerUid == uid()'));
      expect(rules, contains("in ['clinic', 'shelter', 'vendor']"));
    });

    test('workspace records cannot be reassigned to another owner or role', () {
      expect(rules, contains('match /records/{recordId}'));
      expect(rules, contains('request.resource.data.ownerUid == ownerUid'));
      expect(rules, contains('request.resource.data.role == resource.data.role'));
      expect(
        rules,
        contains("hasOnly(['category', 'title', 'detail', 'status', 'updatedAt'])"),
      );
    });

    test('sandbox orders cannot be edited by client SDKs', () {
      final ordersStart = rules.indexOf('match /users/{userId}/orders/{orderId}');
      expect(ordersStart, isNonNegative);
      final ordersEnd = rules.indexOf('match /{path=**}/orders/{orderId}', ordersStart);
      expect(ordersEnd, greaterThan(ordersStart));
      final block = rules.substring(ordersStart, ordersEnd);
      expect(block, contains('allow update: if false;'));
    });

    test('clients can create notifications only in their own inbox', () {
      final start = rules.indexOf('match /users/{userId}/notifications/{notificationId}');
      expect(start, isNonNegative);
      final end = rules.indexOf('match /users/{userId}/slice5Records/{recordId}', start);
      expect(end, greaterThan(start));
      final block = rules.substring(start, end);
      expect(block, contains('allow create: if isSelf(userId)'));
      expect(block, isNot(contains('allow create: if signedIn()')));
    });

    test('doctor verification is Firestore-authoritative and revocable', () {
      final start = rules.indexOf('function isVerifiedDoctor()');
      expect(start, isNonNegative);
      final end = rules.indexOf('function str(', start);
      expect(end, greaterThan(start));
      final block = rules.substring(start, end);
      expect(block, contains(r'/doctors/$(uid())'));
      expect(block, contains(".data.get('verified', false) == true"));
      expect(block, isNot(contains('doctorVerified')));
    });

    test('AI consent is a persisted boolean profile opt-in', () {
      final start = rules.indexOf('match /users/{userId} {');
      final end = rules.indexOf('// ---------- pets', start);
      expect(start, isNonNegative);
      expect(end, greaterThan(start));
      final block = rules.substring(start, end);
      expect(block, contains("get('aiConsent', false) is bool"));
      expect(block, contains("get('aiConsentUpdatedAt', request.time) is timestamp"));
    });
  });
}
