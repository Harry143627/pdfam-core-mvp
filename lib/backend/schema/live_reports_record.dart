import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class LiveReportsRecord extends FirestoreRecord {
  LiveReportsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "session_id" field.
  String? _sessionId;
  String get sessionId => _sessionId ?? '';
  bool hasSessionId() => _sessionId != null;

  // "reporter_uid" field.
  String? _reporterUid;
  String get reporterUid => _reporterUid ?? '';
  bool hasReporterUid() => _reporterUid != null;

  // "reporter_handle" field.
  String? _reporterHandle;
  String get reporterHandle => _reporterHandle ?? '';
  bool hasReporterHandle() => _reporterHandle != null;

  // "reported_uid" field.
  String? _reportedUid;
  String get reportedUid => _reportedUid ?? '';
  bool hasReportedUid() => _reportedUid != null;

  // "reason" field.
  String? _reason;
  String get reason => _reason ?? '';
  bool hasReason() => _reason != null;

  // "details" field.
  String? _details;
  String get details => _details ?? '';
  bool hasDetails() => _details != null;

  // "status" field.
  String? _status;
  String get status => _status ?? '';
  bool hasStatus() => _status != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  void _initializeFields() {
    _sessionId = snapshotData['session_id'] as String?;
    _reporterUid = snapshotData['reporter_uid'] as String?;
    _reporterHandle = snapshotData['reporter_handle'] as String?;
    _reportedUid = snapshotData['reported_uid'] as String?;
    _reason = snapshotData['reason'] as String?;
    _details = snapshotData['details'] as String?;
    _status = snapshotData['status'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('liveReports');

  static Stream<LiveReportsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => LiveReportsRecord.fromSnapshot(s));

  static Future<LiveReportsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => LiveReportsRecord.fromSnapshot(s));

  static LiveReportsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      LiveReportsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static LiveReportsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      LiveReportsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'LiveReportsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is LiveReportsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createLiveReportsRecordData({
  String? sessionId,
  String? reporterUid,
  String? reporterHandle,
  String? reportedUid,
  String? reason,
  String? details,
  String? status,
  DateTime? createdAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'session_id': sessionId,
      'reporter_uid': reporterUid,
      'reporter_handle': reporterHandle,
      'reported_uid': reportedUid,
      'reason': reason,
      'details': details,
      'status': status,
      'created_at': createdAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class LiveReportsRecordDocumentEquality implements Equality<LiveReportsRecord> {
  const LiveReportsRecordDocumentEquality();

  @override
  bool equals(LiveReportsRecord? e1, LiveReportsRecord? e2) {
    return e1?.sessionId == e2?.sessionId &&
        e1?.reporterUid == e2?.reporterUid &&
        e1?.reporterHandle == e2?.reporterHandle &&
        e1?.reportedUid == e2?.reportedUid &&
        e1?.reason == e2?.reason &&
        e1?.details == e2?.details &&
        e1?.status == e2?.status &&
        e1?.createdAt == e2?.createdAt;
  }

  @override
  int hash(LiveReportsRecord? e) => const ListEquality().hash([
        e?.sessionId,
        e?.reporterUid,
        e?.reporterHandle,
        e?.reportedUid,
        e?.reason,
        e?.details,
        e?.status,
        e?.createdAt
      ]);

  @override
  bool isValidKey(Object? o) => o is LiveReportsRecord;
}
