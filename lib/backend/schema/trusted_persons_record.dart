import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class TrustedPersonsRecord extends FirestoreRecord {
  TrustedPersonsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "owner_uid" field.
  String? _ownerUid;
  String get ownerUid => _ownerUid ?? '';
  bool hasOwnerUid() => _ownerUid != null;

  // "full_name" field.
  String? _fullName;
  String get fullName => _fullName ?? '';
  bool hasFullName() => _fullName != null;

  // "relationship" field.
  String? _relationship;
  String get relationship => _relationship ?? '';
  bool hasRelationship() => _relationship != null;

  // "phone" field.
  String? _phone;
  String get phone => _phone ?? '';
  bool hasPhone() => _phone != null;

  // "email" field.
  String? _email;
  String get email => _email ?? '';
  bool hasEmail() => _email != null;

  // "poa_type" field.
  String? _poaType;
  String get poaType => _poaType ?? '';
  bool hasPoaType() => _poaType != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  void _initializeFields() {
    _ownerUid = snapshotData['owner_uid'] as String?;
    _fullName = snapshotData['full_name'] as String?;
    _relationship = snapshotData['relationship'] as String?;
    _phone = snapshotData['phone'] as String?;
    _email = snapshotData['email'] as String?;
    _poaType = snapshotData['poa_type'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('trustedPersons');

  static Stream<TrustedPersonsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => TrustedPersonsRecord.fromSnapshot(s));

  static Future<TrustedPersonsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => TrustedPersonsRecord.fromSnapshot(s));

  static TrustedPersonsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      TrustedPersonsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static TrustedPersonsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      TrustedPersonsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'TrustedPersonsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is TrustedPersonsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createTrustedPersonsRecordData({
  String? ownerUid,
  String? fullName,
  String? relationship,
  String? phone,
  String? email,
  String? poaType,
  DateTime? createdAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'owner_uid': ownerUid,
      'full_name': fullName,
      'relationship': relationship,
      'phone': phone,
      'email': email,
      'poa_type': poaType,
      'created_at': createdAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class TrustedPersonsRecordDocumentEquality
    implements Equality<TrustedPersonsRecord> {
  const TrustedPersonsRecordDocumentEquality();

  @override
  bool equals(TrustedPersonsRecord? e1, TrustedPersonsRecord? e2) {
    return e1?.ownerUid == e2?.ownerUid &&
        e1?.fullName == e2?.fullName &&
        e1?.relationship == e2?.relationship &&
        e1?.phone == e2?.phone &&
        e1?.email == e2?.email &&
        e1?.poaType == e2?.poaType &&
        e1?.createdAt == e2?.createdAt;
  }

  @override
  int hash(TrustedPersonsRecord? e) => const ListEquality().hash([
        e?.ownerUid,
        e?.fullName,
        e?.relationship,
        e?.phone,
        e?.email,
        e?.poaType,
        e?.createdAt
      ]);

  @override
  bool isValidKey(Object? o) => o is TrustedPersonsRecord;
}
