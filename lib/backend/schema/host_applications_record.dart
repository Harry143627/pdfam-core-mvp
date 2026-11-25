import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class HostApplicationsRecord extends FirestoreRecord {
  HostApplicationsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "applicant_uid" field.
  String? _applicantUid;
  String get applicantUid => _applicantUid ?? '';
  bool hasApplicantUid() => _applicantUid != null;

  // "applicant_handle" field.
  String? _applicantHandle;
  String get applicantHandle => _applicantHandle ?? '';
  bool hasApplicantHandle() => _applicantHandle != null;

  // "reason" field.
  String? _reason;
  String get reason => _reason ?? '';
  bool hasReason() => _reason != null;

  // "experience" field.
  String? _experience;
  String get experience => _experience ?? '';
  bool hasExperience() => _experience != null;

  // "preferred_mode" field.
  String? _preferredMode;
  String get preferredMode => _preferredMode ?? '';
  bool hasPreferredMode() => _preferredMode != null;

  // "status" field.
  String? _status;
  String get status => _status ?? '';
  bool hasStatus() => _status != null;

  // "admin_note" field.
  String? _adminNote;
  String get adminNote => _adminNote ?? '';
  bool hasAdminNote() => _adminNote != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  // "reviewed_at" field.
  DateTime? _reviewedAt;
  DateTime? get reviewedAt => _reviewedAt;
  bool hasReviewedAt() => _reviewedAt != null;

  void _initializeFields() {
    _applicantUid = snapshotData['applicant_uid'] as String?;
    _applicantHandle = snapshotData['applicant_handle'] as String?;
    _reason = snapshotData['reason'] as String?;
    _experience = snapshotData['experience'] as String?;
    _preferredMode = snapshotData['preferred_mode'] as String?;
    _status = snapshotData['status'] as String?;
    _adminNote = snapshotData['admin_note'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
    _reviewedAt = snapshotData['reviewed_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('hostApplications');

  static Stream<HostApplicationsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => HostApplicationsRecord.fromSnapshot(s));

  static Future<HostApplicationsRecord> getDocumentOnce(
          DocumentReference ref) =>
      ref.get().then((s) => HostApplicationsRecord.fromSnapshot(s));

  static HostApplicationsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      HostApplicationsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static HostApplicationsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      HostApplicationsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'HostApplicationsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is HostApplicationsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createHostApplicationsRecordData({
  String? applicantUid,
  String? applicantHandle,
  String? reason,
  String? experience,
  String? preferredMode,
  String? status,
  String? adminNote,
  DateTime? createdAt,
  DateTime? reviewedAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'applicant_uid': applicantUid,
      'applicant_handle': applicantHandle,
      'reason': reason,
      'experience': experience,
      'preferred_mode': preferredMode,
      'status': status,
      'admin_note': adminNote,
      'created_at': createdAt,
      'reviewed_at': reviewedAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class HostApplicationsRecordDocumentEquality
    implements Equality<HostApplicationsRecord> {
  const HostApplicationsRecordDocumentEquality();

  @override
  bool equals(HostApplicationsRecord? e1, HostApplicationsRecord? e2) {
    return e1?.applicantUid == e2?.applicantUid &&
        e1?.applicantHandle == e2?.applicantHandle &&
        e1?.reason == e2?.reason &&
        e1?.experience == e2?.experience &&
        e1?.preferredMode == e2?.preferredMode &&
        e1?.status == e2?.status &&
        e1?.adminNote == e2?.adminNote &&
        e1?.createdAt == e2?.createdAt &&
        e1?.reviewedAt == e2?.reviewedAt;
  }

  @override
  int hash(HostApplicationsRecord? e) => const ListEquality().hash([
        e?.applicantUid,
        e?.applicantHandle,
        e?.reason,
        e?.experience,
        e?.preferredMode,
        e?.status,
        e?.adminNote,
        e?.createdAt,
        e?.reviewedAt
      ]);

  @override
  bool isValidKey(Object? o) => o is HostApplicationsRecord;
}
