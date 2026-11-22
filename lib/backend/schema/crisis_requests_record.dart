import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class CrisisRequestsRecord extends FirestoreRecord {
  CrisisRequestsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "owner_uid" field.
  String? _ownerUid;
  String get ownerUid => _ownerUid ?? '';
  bool hasOwnerUid() => _ownerUid != null;

  // "owner_handle" field.
  String? _ownerHandle;
  String get ownerHandle => _ownerHandle ?? '';
  bool hasOwnerHandle() => _ownerHandle != null;

  // "request_type" field.
  String? _requestType;
  String get requestType => _requestType ?? '';
  bool hasRequestType() => _requestType != null;

  // "situation_type" field.
  String? _situationType;
  String get situationType => _situationType ?? '';
  bool hasSituationType() => _situationType != null;

  // "description" field.
  String? _description;
  String get description => _description ?? '';
  bool hasDescription() => _description != null;

  // "help_needed" field.
  String? _helpNeeded;
  String get helpNeeded => _helpNeeded ?? '';
  bool hasHelpNeeded() => _helpNeeded != null;

  // "amount_requested_cents" field.
  int? _amountRequestedCents;
  int get amountRequestedCents => _amountRequestedCents ?? 0;
  bool hasAmountRequestedCents() => _amountRequestedCents != null;

  // "urgency" field.
  String? _urgency;
  String get urgency => _urgency ?? '';
  bool hasUrgency() => _urgency != null;

  // "safe_contact_method" field.
  String? _safeContactMethod;
  String get safeContactMethod => _safeContactMethod ?? '';
  bool hasSafeContactMethod() => _safeContactMethod != null;

  // "safe_contact_value" field.
  String? _safeContactValue;
  String get safeContactValue => _safeContactValue ?? '';
  bool hasSafeContactValue() => _safeContactValue != null;

  // "safe_contact_time" field.
  String? _safeContactTime;
  String get safeContactTime => _safeContactTime ?? '';
  bool hasSafeContactTime() => _safeContactTime != null;

  // "age_group" field.
  String? _ageGroup;
  String get ageGroup => _ageGroup ?? '';
  bool hasAgeGroup() => _ageGroup != null;

  // "consent" field.
  bool? _consent;
  bool get consent => _consent ?? false;
  bool hasConsent() => _consent != null;

  // "status" field.
  String? _status;
  String get status => _status ?? '';
  bool hasStatus() => _status != null;

  // "admin_note" field.
  String? _adminNote;
  String get adminNote => _adminNote ?? '';
  bool hasAdminNote() => _adminNote != null;

  // "voucher_code" field.
  String? _voucherCode;
  String get voucherCode => _voucherCode ?? '';
  bool hasVoucherCode() => _voucherCode != null;

  // "voucher_value_cents" field.
  int? _voucherValueCents;
  int get voucherValueCents => _voucherValueCents ?? 0;
  bool hasVoucherValueCents() => _voucherValueCents != null;

  // "voucher_service" field.
  String? _voucherService;
  String get voucherService => _voucherService ?? '';
  bool hasVoucherService() => _voucherService != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  // "updated_at" field.
  DateTime? _updatedAt;
  DateTime? get updatedAt => _updatedAt;
  bool hasUpdatedAt() => _updatedAt != null;

  // "reviewed_at" field.
  DateTime? _reviewedAt;
  DateTime? get reviewedAt => _reviewedAt;
  bool hasReviewedAt() => _reviewedAt != null;

  void _initializeFields() {
    _ownerUid = snapshotData['owner_uid'] as String?;
    _ownerHandle = snapshotData['owner_handle'] as String?;
    _requestType = snapshotData['request_type'] as String?;
    _situationType = snapshotData['situation_type'] as String?;
    _description = snapshotData['description'] as String?;
    _helpNeeded = snapshotData['help_needed'] as String?;
    _amountRequestedCents =
        castToType<int>(snapshotData['amount_requested_cents']);
    _urgency = snapshotData['urgency'] as String?;
    _safeContactMethod = snapshotData['safe_contact_method'] as String?;
    _safeContactValue = snapshotData['safe_contact_value'] as String?;
    _safeContactTime = snapshotData['safe_contact_time'] as String?;
    _ageGroup = snapshotData['age_group'] as String?;
    _consent = snapshotData['consent'] as bool?;
    _status = snapshotData['status'] as String?;
    _adminNote = snapshotData['admin_note'] as String?;
    _voucherCode = snapshotData['voucher_code'] as String?;
    _voucherValueCents = castToType<int>(snapshotData['voucher_value_cents']);
    _voucherService = snapshotData['voucher_service'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
    _updatedAt = snapshotData['updated_at'] as DateTime?;
    _reviewedAt = snapshotData['reviewed_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('crisisRequests');

  static Stream<CrisisRequestsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => CrisisRequestsRecord.fromSnapshot(s));

  static Future<CrisisRequestsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => CrisisRequestsRecord.fromSnapshot(s));

  static CrisisRequestsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      CrisisRequestsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static CrisisRequestsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      CrisisRequestsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'CrisisRequestsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is CrisisRequestsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createCrisisRequestsRecordData({
  String? ownerUid,
  String? ownerHandle,
  String? requestType,
  String? situationType,
  String? description,
  String? helpNeeded,
  int? amountRequestedCents,
  String? urgency,
  String? safeContactMethod,
  String? safeContactValue,
  String? safeContactTime,
  String? ageGroup,
  bool? consent,
  String? status,
  String? adminNote,
  String? voucherCode,
  int? voucherValueCents,
  String? voucherService,
  DateTime? createdAt,
  DateTime? updatedAt,
  DateTime? reviewedAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'owner_uid': ownerUid,
      'owner_handle': ownerHandle,
      'request_type': requestType,
      'situation_type': situationType,
      'description': description,
      'help_needed': helpNeeded,
      'amount_requested_cents': amountRequestedCents,
      'urgency': urgency,
      'safe_contact_method': safeContactMethod,
      'safe_contact_value': safeContactValue,
      'safe_contact_time': safeContactTime,
      'age_group': ageGroup,
      'consent': consent,
      'status': status,
      'admin_note': adminNote,
      'voucher_code': voucherCode,
      'voucher_value_cents': voucherValueCents,
      'voucher_service': voucherService,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'reviewed_at': reviewedAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class CrisisRequestsRecordDocumentEquality
    implements Equality<CrisisRequestsRecord> {
  const CrisisRequestsRecordDocumentEquality();

  @override
  bool equals(CrisisRequestsRecord? e1, CrisisRequestsRecord? e2) {
    return e1?.ownerUid == e2?.ownerUid &&
        e1?.ownerHandle == e2?.ownerHandle &&
        e1?.requestType == e2?.requestType &&
        e1?.situationType == e2?.situationType &&
        e1?.description == e2?.description &&
        e1?.helpNeeded == e2?.helpNeeded &&
        e1?.amountRequestedCents == e2?.amountRequestedCents &&
        e1?.urgency == e2?.urgency &&
        e1?.safeContactMethod == e2?.safeContactMethod &&
        e1?.safeContactValue == e2?.safeContactValue &&
        e1?.safeContactTime == e2?.safeContactTime &&
        e1?.ageGroup == e2?.ageGroup &&
        e1?.consent == e2?.consent &&
        e1?.status == e2?.status &&
        e1?.adminNote == e2?.adminNote &&
        e1?.voucherCode == e2?.voucherCode &&
        e1?.voucherValueCents == e2?.voucherValueCents &&
        e1?.voucherService == e2?.voucherService &&
        e1?.createdAt == e2?.createdAt &&
        e1?.updatedAt == e2?.updatedAt &&
        e1?.reviewedAt == e2?.reviewedAt;
  }

  @override
  int hash(CrisisRequestsRecord? e) => const ListEquality().hash([
        e?.ownerUid,
        e?.ownerHandle,
        e?.requestType,
        e?.situationType,
        e?.description,
        e?.helpNeeded,
        e?.amountRequestedCents,
        e?.urgency,
        e?.safeContactMethod,
        e?.safeContactValue,
        e?.safeContactTime,
        e?.ageGroup,
        e?.consent,
        e?.status,
        e?.adminNote,
        e?.voucherCode,
        e?.voucherValueCents,
        e?.voucherService,
        e?.createdAt,
        e?.updatedAt,
        e?.reviewedAt
      ]);

  @override
  bool isValidKey(Object? o) => o is CrisisRequestsRecord;
}
