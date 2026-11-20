import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class MutualAidTransactionsRecord extends FirestoreRecord {
  MutualAidTransactionsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "owner_uid" field.
  String? _ownerUid;
  String get ownerUid => _ownerUid ?? '';
  bool hasOwnerUid() => _ownerUid != null;

  // "direction" field.
  String? _direction;
  String get direction => _direction ?? '';
  bool hasDirection() => _direction != null;

  // "amount" field.
  double? _amount;
  double get amount => _amount ?? 0.0;
  bool hasAmount() => _amount != null;

  // "counterpart_name" field.
  String? _counterpartName;
  String get counterpartName => _counterpartName ?? '';
  bool hasCounterpartName() => _counterpartName != null;

  // "note" field.
  String? _note;
  String get note => _note ?? '';
  bool hasNote() => _note != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  void _initializeFields() {
    _ownerUid = snapshotData['owner_uid'] as String?;
    _direction = snapshotData['direction'] as String?;
    _amount = castToType<double>(snapshotData['amount']);
    _counterpartName = snapshotData['counterpart_name'] as String?;
    _note = snapshotData['note'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('mutualAidTransactions');

  static Stream<MutualAidTransactionsRecord> getDocument(
          DocumentReference ref) =>
      ref.snapshots().map((s) => MutualAidTransactionsRecord.fromSnapshot(s));

  static Future<MutualAidTransactionsRecord> getDocumentOnce(
          DocumentReference ref) =>
      ref.get().then((s) => MutualAidTransactionsRecord.fromSnapshot(s));

  static MutualAidTransactionsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      MutualAidTransactionsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static MutualAidTransactionsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      MutualAidTransactionsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'MutualAidTransactionsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is MutualAidTransactionsRecord &&
      reference.path == other.reference.path;
}

Map<String, dynamic> createMutualAidTransactionsRecordData({
  String? ownerUid,
  String? direction,
  double? amount,
  String? counterpartName,
  String? note,
  DateTime? createdAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'owner_uid': ownerUid,
      'direction': direction,
      'amount': amount,
      'counterpart_name': counterpartName,
      'note': note,
      'created_at': createdAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class MutualAidTransactionsRecordDocumentEquality
    implements Equality<MutualAidTransactionsRecord> {
  const MutualAidTransactionsRecordDocumentEquality();

  @override
  bool equals(
      MutualAidTransactionsRecord? e1, MutualAidTransactionsRecord? e2) {
    return e1?.ownerUid == e2?.ownerUid &&
        e1?.direction == e2?.direction &&
        e1?.amount == e2?.amount &&
        e1?.counterpartName == e2?.counterpartName &&
        e1?.note == e2?.note &&
        e1?.createdAt == e2?.createdAt;
  }

  @override
  int hash(MutualAidTransactionsRecord? e) => const ListEquality().hash([
        e?.ownerUid,
        e?.direction,
        e?.amount,
        e?.counterpartName,
        e?.note,
        e?.createdAt
      ]);

  @override
  bool isValidKey(Object? o) => o is MutualAidTransactionsRecord;
}
