import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class LiveSessionsRecord extends FirestoreRecord {
  LiveSessionsRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "host_uid" field.
  String? _hostUid;
  String get hostUid => _hostUid ?? '';
  bool hasHostUid() => _hostUid != null;

  // "host_handle" field.
  String? _hostHandle;
  String get hostHandle => _hostHandle ?? '';
  bool hasHostHandle() => _hostHandle != null;

  // "title" field.
  String? _title;
  String get title => _title ?? '';
  bool hasTitle() => _title != null;

  // "description" field.
  String? _description;
  String get description => _description ?? '';
  bool hasDescription() => _description != null;

  // "mode" field.
  String? _mode;
  String get mode => _mode ?? '';
  bool hasMode() => _mode != null;

  // "category" field.
  String? _category;
  String get category => _category ?? '';
  bool hasCategory() => _category != null;

  // "status" field.
  String? _status;
  String get status => _status ?? '';
  bool hasStatus() => _status != null;

  // "channel_name" field.
  String? _channelName;
  String get channelName => _channelName ?? '';
  bool hasChannelName() => _channelName != null;

  // "featured_handle" field.
  String? _featuredHandle;
  String get featuredHandle => _featuredHandle ?? '';
  bool hasFeaturedHandle() => _featuredHandle != null;

  // "viewer_count" field.
  int? _viewerCount;
  int get viewerCount => _viewerCount ?? 0;
  bool hasViewerCount() => _viewerCount != null;

  // "heart_count" field.
  int? _heartCount;
  int get heartCount => _heartCount ?? 0;
  bool hasHeartCount() => _heartCount != null;

  // "speaker_uids" field.
  List<String>? _speakerUids;
  List<String> get speakerUids => _speakerUids ?? const [];
  bool hasSpeakerUids() => _speakerUids != null;

  // "raised_hand_uids" field.
  List<String>? _raisedHandUids;
  List<String> get raisedHandUids => _raisedHandUids ?? const [];
  bool hasRaisedHandUids() => _raisedHandUids != null;

  // "muted_uids" field.
  List<String>? _mutedUids;
  List<String> get mutedUids => _mutedUids ?? const [];
  bool hasMutedUids() => _mutedUids != null;

  // "removed_uids" field.
  List<String>? _removedUids;
  List<String> get removedUids => _removedUids ?? const [];
  bool hasRemovedUids() => _removedUids != null;

  // "started_at" field.
  DateTime? _startedAt;
  DateTime? get startedAt => _startedAt;
  bool hasStartedAt() => _startedAt != null;

  // "ended_at" field.
  DateTime? _endedAt;
  DateTime? get endedAt => _endedAt;
  bool hasEndedAt() => _endedAt != null;

  void _initializeFields() {
    _hostUid = snapshotData['host_uid'] as String?;
    _hostHandle = snapshotData['host_handle'] as String?;
    _title = snapshotData['title'] as String?;
    _description = snapshotData['description'] as String?;
    _mode = snapshotData['mode'] as String?;
    _category = snapshotData['category'] as String?;
    _status = snapshotData['status'] as String?;
    _channelName = snapshotData['channel_name'] as String?;
    _featuredHandle = snapshotData['featured_handle'] as String?;
    _viewerCount = castToType<int>(snapshotData['viewer_count']);
    _heartCount = castToType<int>(snapshotData['heart_count']);
    _speakerUids = getDataList(snapshotData['speaker_uids']);
    _raisedHandUids = getDataList(snapshotData['raised_hand_uids']);
    _mutedUids = getDataList(snapshotData['muted_uids']);
    _removedUids = getDataList(snapshotData['removed_uids']);
    _startedAt = snapshotData['started_at'] as DateTime?;
    _endedAt = snapshotData['ended_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('liveSessions');

  static Stream<LiveSessionsRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => LiveSessionsRecord.fromSnapshot(s));

  static Future<LiveSessionsRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => LiveSessionsRecord.fromSnapshot(s));

  static LiveSessionsRecord fromSnapshot(DocumentSnapshot snapshot) =>
      LiveSessionsRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static LiveSessionsRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      LiveSessionsRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'LiveSessionsRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is LiveSessionsRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createLiveSessionsRecordData({
  String? hostUid,
  String? hostHandle,
  String? title,
  String? description,
  String? mode,
  String? category,
  String? status,
  String? channelName,
  String? featuredHandle,
  int? viewerCount,
  int? heartCount,
  DateTime? startedAt,
  DateTime? endedAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'host_uid': hostUid,
      'host_handle': hostHandle,
      'title': title,
      'description': description,
      'mode': mode,
      'category': category,
      'status': status,
      'channel_name': channelName,
      'featured_handle': featuredHandle,
      'viewer_count': viewerCount,
      'heart_count': heartCount,
      'started_at': startedAt,
      'ended_at': endedAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class LiveSessionsRecordDocumentEquality
    implements Equality<LiveSessionsRecord> {
  const LiveSessionsRecordDocumentEquality();

  @override
  bool equals(LiveSessionsRecord? e1, LiveSessionsRecord? e2) {
    const listEquality = ListEquality();
    return e1?.hostUid == e2?.hostUid &&
        e1?.hostHandle == e2?.hostHandle &&
        e1?.title == e2?.title &&
        e1?.description == e2?.description &&
        e1?.mode == e2?.mode &&
        e1?.category == e2?.category &&
        e1?.status == e2?.status &&
        e1?.channelName == e2?.channelName &&
        e1?.featuredHandle == e2?.featuredHandle &&
        e1?.viewerCount == e2?.viewerCount &&
        e1?.heartCount == e2?.heartCount &&
        listEquality.equals(e1?.speakerUids, e2?.speakerUids) &&
        listEquality.equals(e1?.raisedHandUids, e2?.raisedHandUids) &&
        listEquality.equals(e1?.mutedUids, e2?.mutedUids) &&
        listEquality.equals(e1?.removedUids, e2?.removedUids) &&
        e1?.startedAt == e2?.startedAt &&
        e1?.endedAt == e2?.endedAt;
  }

  @override
  int hash(LiveSessionsRecord? e) => const ListEquality().hash([
        e?.hostUid,
        e?.hostHandle,
        e?.title,
        e?.description,
        e?.mode,
        e?.category,
        e?.status,
        e?.channelName,
        e?.featuredHandle,
        e?.viewerCount,
        e?.heartCount,
        const ListEquality().hash(e?.speakerUids),
        const ListEquality().hash(e?.raisedHandUids),
        const ListEquality().hash(e?.mutedUids),
        const ListEquality().hash(e?.removedUids),
        e?.startedAt,
        e?.endedAt
      ]);

  @override
  bool isValidKey(Object? o) => o is LiveSessionsRecord;
}
