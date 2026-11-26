import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class SavingsDepositsRecord extends FirestoreRecord {
  SavingsDepositsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "owner_uid" field.
  String? _ownerUid;
  String get ownerUid => _ownerUid ?? '';
  bool hasOwnerUid() => _ownerUid != null;

  // "amount" field.
  double? _amount;
  double get amount => _amount ?? 0.0;
  bool hasAmount() => _amount != null;

  // "note" field.
  String? _note;
  String get note => _note ?? '';
  bool hasNote() => _note != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  // "source" field.
  String? _source;
  String get source => _source ?? '';
  bool hasSource() => _source != null;

  void _initializeFields() {
    _ownerUid = snapshotData['owner_uid'] as String?;
    _amount = castToType<double>(snapshotData['amount']);
    _note = snapshotData['note'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
    _source = snapshotData['source'] as String?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('savingsDeposits');

  static Stream<SavingsDepositsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => SavingsDepositsRecord.fromSnapshot(s));

  static Future<SavingsDepositsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => SavingsDepositsRecord.fromSnapshot(s));

  static SavingsDepositsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      SavingsDepositsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static SavingsDepositsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      SavingsDepositsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'SavingsDepositsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is SavingsDepositsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createSavingsDepositsRecordData({
  String? ownerUid,
  double? amount,
  String? note,
  DateTime? createdAt,
  String? source,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'owner_uid': ownerUid,
      'amount': amount,
      'note': note,
      'created_at': createdAt,
      'source': source,
    }.withoutNulls,
  );

  return firestoreData;
}

class SavingsDepositsRecordDocumentEquality
    implements Equality<SavingsDepositsRecord> {
  const SavingsDepositsRecordDocumentEquality();

  @override
  bool equals(SavingsDepositsRecord? e1, SavingsDepositsRecord? e2) {
    return e1?.ownerUid == e2?.ownerUid &&
        e1?.amount == e2?.amount &&
        e1?.note == e2?.note &&
        e1?.createdAt == e2?.createdAt &&
        e1?.source == e2?.source;
  }

  @override
  int hash(SavingsDepositsRecord? e) => const ListEquality()
      .hash([e?.ownerUid, e?.amount, e?.note, e?.createdAt, e?.source]);

  @override
  bool isValidKey(Object? o) => o is SavingsDepositsRecord;
}
