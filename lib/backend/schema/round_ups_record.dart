import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class RoundUpsRecord extends FirestoreRecord {
  RoundUpsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "owner_uid" field.
  String? _ownerUid;
  String get ownerUid => _ownerUid ?? '';
  bool hasOwnerUid() => _ownerUid != null;

  // "transaction_id" field.
  String? _transactionId;
  String get transactionId => _transactionId ?? '';
  bool hasTransactionId() => _transactionId != null;

  // "account_id" field.
  String? _accountId;
  String get accountId => _accountId ?? '';
  bool hasAccountId() => _accountId != null;

  // "merchant_name" field.
  String? _merchantName;
  String get merchantName => _merchantName ?? '';
  bool hasMerchantName() => _merchantName != null;

  // "amount_cents" field.
  int? _amountCents;
  int get amountCents => _amountCents ?? 0;
  bool hasAmountCents() => _amountCents != null;

  // "roundup_cents" field.
  int? _roundupCents;
  int get roundupCents => _roundupCents ?? 0;
  bool hasRoundupCents() => _roundupCents != null;

  // "status" field.
  String? _status;
  String get status => _status ?? '';
  bool hasStatus() => _status != null;

  // "week_key" field.
  String? _weekKey;
  String get weekKey => _weekKey ?? '';
  bool hasWeekKey() => _weekKey != null;

  // "transaction_date" field.
  DateTime? _transactionDate;
  DateTime? get transactionDate => _transactionDate;
  bool hasTransactionDate() => _transactionDate != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  void _initializeFields() {
    _ownerUid = snapshotData['owner_uid'] as String?;
    _transactionId = snapshotData['transaction_id'] as String?;
    _accountId = snapshotData['account_id'] as String?;
    _merchantName = snapshotData['merchant_name'] as String?;
    _amountCents = castToType<int>(snapshotData['amount_cents']);
    _roundupCents = castToType<int>(snapshotData['roundup_cents']);
    _status = snapshotData['status'] as String?;
    _weekKey = snapshotData['week_key'] as String?;
    _transactionDate = snapshotData['transaction_date'] as DateTime?;
    _createdAt = snapshotData['created_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('roundUps');

  static Stream<RoundUpsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => RoundUpsRecord.fromSnapshot(s));

  static Future<RoundUpsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => RoundUpsRecord.fromSnapshot(s));

  static RoundUpsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      RoundUpsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static RoundUpsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      RoundUpsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'RoundUpsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is RoundUpsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createRoundUpsRecordData({
  String? ownerUid,
  String? transactionId,
  String? accountId,
  String? merchantName,
  int? amountCents,
  int? roundupCents,
  String? status,
  String? weekKey,
  DateTime? transactionDate,
  DateTime? createdAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'owner_uid': ownerUid,
      'transaction_id': transactionId,
      'account_id': accountId,
      'merchant_name': merchantName,
      'amount_cents': amountCents,
      'roundup_cents': roundupCents,
      'status': status,
      'week_key': weekKey,
      'transaction_date': transactionDate,
      'created_at': createdAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class RoundUpsRecordDocumentEquality implements Equality<RoundUpsRecord> {
  const RoundUpsRecordDocumentEquality();

  @override
  bool equals(RoundUpsRecord? e1, RoundUpsRecord? e2) {
    return e1?.ownerUid == e2?.ownerUid &&
        e1?.transactionId == e2?.transactionId &&
        e1?.accountId == e2?.accountId &&
        e1?.merchantName == e2?.merchantName &&
        e1?.amountCents == e2?.amountCents &&
        e1?.roundupCents == e2?.roundupCents &&
        e1?.status == e2?.status &&
        e1?.weekKey == e2?.weekKey &&
        e1?.transactionDate == e2?.transactionDate &&
        e1?.createdAt == e2?.createdAt;
  }

  @override
  int hash(RoundUpsRecord? e) => const ListEquality().hash([
        e?.ownerUid,
        e?.transactionId,
        e?.accountId,
        e?.merchantName,
        e?.amountCents,
        e?.roundupCents,
        e?.status,
        e?.weekKey,
        e?.transactionDate,
        e?.createdAt
      ]);

  @override
  bool isValidKey(Object? o) => o is RoundUpsRecord;
}
