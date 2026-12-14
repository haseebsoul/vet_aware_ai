import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? dateTimeFromFirestore(Object? value) {
  if (value is Timestamp) return value.toDate().toLocal();
  if (value is DateTime) return value.toLocal();
  if (value is String) return DateTime.tryParse(value)?.toLocal();
  return null;
}

Timestamp timestampFromDateTime(DateTime value) => Timestamp.fromDate(value.toUtc());

List<String> stringList(Object? value) => value is Iterable
    ? value.whereType<String>().map((item) => item.trim()).where((item) => item.isNotEmpty).toList()
    : <String>[];
