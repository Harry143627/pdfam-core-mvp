import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class LiveMessagesRecord extends FirestoreRecord {
  LiveMessagesRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "session_id" field.
  String? _sessionId;
  String get sessionId => _sessionId ?? '';
  bool hasSessionId() => _sessionId != null;

  // "sender_uid" field.
  String? _senderUid;
  String get senderUid => _senderUid ?? '';
  bool hasSenderUid() => _senderUid != null;

  // "sender_handle" field.
  String? _senderHandle;
  String get senderHandle => _senderHandle ?? '';
  bool hasSenderHandle() => _senderHandle != null;

  // "text" field.
  String? _text;
  String get text => _text ?? '';
  bool hasText() => _text != null;

  // "type" field.
  String? _type;
  String get type => _type ?? '';
  bool hasType() => _type != null;

  // "deleted" field.
  bool? _deleted;
  bool get deleted => _deleted ?? false;
  bool hasDeleted() => _deleted != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  void _initializeFields() {
    _sessionId = snapshotData['session_id'] as String?;
    _senderUid = snapshotData['sender_uid'] as String?;
    _senderHandle = snapshotData['sender_handle'] as String?;
    _text = snapshotData['text'] as String?;
    _type = snapshotData['type'] as String?;
    _deleted = snapshotData['deleted'] as bool?;
    _createdAt = snapshotData['created_at'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('liveMessages');

  static Stream<LiveMessagesRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => LiveMessagesRecord.fromSnapshot(s));

  static Future<LiveMessagesRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => LiveMessagesRecord.fromSnapshot(s));

  static LiveMessagesRecord fromSnapshot(DocumentSnapshot snapshot) =>
      LiveMessagesRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static LiveMessagesRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      LiveMessagesRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'LiveMessagesRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is LiveMessagesRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createLiveMessagesRecordData({
  String? sessionId,
  String? senderUid,
  String? senderHandle,
  String? text,
  String? type,
  bool? deleted,
  DateTime? createdAt,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'session_id': sessionId,
      'sender_uid': senderUid,
      'sender_handle': senderHandle,
      'text': text,
      'type': type,
      'deleted': deleted,
      'created_at': createdAt,
    }.withoutNulls,
  );

  return firestoreData;
}

class LiveMessagesRecordDocumentEquality
    implements Equality<LiveMessagesRecord> {
  const LiveMessagesRecordDocumentEquality();

  @override
  bool equals(LiveMessagesRecord? e1, LiveMessagesRecord? e2) {
    return e1?.sessionId == e2?.sessionId &&
        e1?.senderUid == e2?.senderUid &&
        e1?.senderHandle == e2?.senderHandle &&
        e1?.text == e2?.text &&
        e1?.type == e2?.type &&
        e1?.deleted == e2?.deleted &&
        e1?.createdAt == e2?.createdAt;
  }

  @override
  int hash(LiveMessagesRecord? e) => const ListEquality().hash([
        e?.sessionId,
        e?.senderUid,
        e?.senderHandle,
        e?.text,
        e?.type,
        e?.deleted,
        e?.createdAt
      ]);

  @override
  bool isValidKey(Object? o) => o is LiveMessagesRecord;
}
