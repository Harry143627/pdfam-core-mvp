import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class LinkedAccountsRecord extends FirestoreRecord {
  LinkedAccountsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "owner_uid" field.
  String? _ownerUid;
  String get ownerUid => _ownerUid ?? '';
  bool hasOwnerUid() => _ownerUid != null;

  // "item_id" field.
  String? _itemId;
  String get itemId => _itemId ?? '';
  bool hasItemId() => _itemId != null;

  // "institution_name" field.
  String? _institutionName;
  String get institutionName => _institutionName ?? '';
  bool hasInstitutionName() => _institutionName != null;

  // "account_id" field.
  String? _accountId;
  String get accountId => _accountId ?? '';
  bool hasAccountId() => _accountId != null;

  // "account_name" field.
  String? _accountName;
  String get accountName => _accountName ?? '';
  bool hasAccountName() => _accountName != null;

  // "mask" field.
  String? _mask;
  String get mask => _mask ?? '';
  bool hasMask() => _mask != null;

  // "account_type" field.
  String? _accountType;
  String get accountType => _accountType ?? '';
  bool hasAccountType() => _accountType != null;

  // "status" field.
  String? _status;
  String get status => _status ?? '';
  bool hasStatus() => _status != null;

  // "linked_at" field.
  DateTime? _linkedAt;
  DateTime? get linkedAt => _linkedAt;
  bool hasLinkedAt() => _linkedAt != null;

  void _initializeFields() {
    _ownerUid = snapshotData['owner_uid'] as String?;
    _itemId = snapshotData['item_id'] as String?;
    _institutionName = snapshotData['institution_name'] as String?;
    _accountId = snapshotData['account_id'] as String?;
    _accountName = snapshotData['account_name'] as String?;
    _mask = snapshotData['mask'] as String?;
    _accountType = snapshotData['account_type'] as String?;
    _status = snapshotData['status'] as String?;
    _linkedAt = snapshotData['linked_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('linkedAccounts');

  static Stream<LinkedAccountsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => LinkedAccountsRecord.fromSnapshot(s));

  static Future<LinkedAccountsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => LinkedAccountsRecord.fromSnapshot(s));

  static LinkedAccountsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      LinkedAccountsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static LinkedAccountsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      LinkedAccountsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'LinkedAccountsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is LinkedAccountsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createLinkedAccountsRecordData({
  String? ownerUid,
  String? itemId,
  String? institutionName,
  String? accountId,
  String? accountName,
  String? mask,
  String? accountType,
  String? status,
  DateTime? linkedAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'owner_uid': ownerUid,
      'item_id': itemId,
      'institution_name': institutionName,
      'account_id': accountId,
      'account_name': accountName,
      'mask': mask,
      'account_type': accountType,
      'status': status,
      'linked_at': linkedAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class LinkedAccountsRecordDocumentEquality
    implements Equality<LinkedAccountsRecord> {
  const LinkedAccountsRecordDocumentEquality();

  @override
  bool equals(LinkedAccountsRecord? e1, LinkedAccountsRecord? e2) {
    return e1?.ownerUid == e2?.ownerUid &&
        e1?.itemId == e2?.itemId &&
        e1?.institutionName == e2?.institutionName &&
        e1?.accountId == e2?.accountId &&
        e1?.accountName == e2?.accountName &&
        e1?.mask == e2?.mask &&
        e1?.accountType == e2?.accountType &&
        e1?.status == e2?.status &&
        e1?.linkedAt == e2?.linkedAt;
  }

  @override
  int hash(LinkedAccountsRecord? e) => const ListEquality().hash([
        e?.ownerUid,
        e?.itemId,
        e?.institutionName,
        e?.accountId,
        e?.accountName,
        e?.mask,
        e?.accountType,
        e?.status,
        e?.linkedAt
      ]);

  @override
  bool isValidKey(Object? o) => o is LinkedAccountsRecord;
}
