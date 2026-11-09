import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class PublicProfilesRecord extends FirestoreRecord {
  PublicProfilesRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "uid" field.
  String? _uid;
  String get uid => _uid ?? '';
  bool hasUid() => _uid != null;

  // "handle" field.
  String? _handle;
  String get handle => _handle ?? '';
  bool hasHandle() => _handle != null;

  // "photo_url" field.
  String? _photoUrl;
  String get photoUrl => _photoUrl ?? '';
  bool hasPhotoUrl() => _photoUrl != null;

  // "member_since" field.
  DateTime? _memberSince;
  DateTime? get memberSince => _memberSince;
  bool hasMemberSince() => _memberSince != null;

  void _initializeFields() {
    _uid = snapshotData['uid'] as String?;
    _handle = snapshotData['handle'] as String?;
    _photoUrl = snapshotData['photo_url'] as String?;
    _memberSince = snapshotData['member_since'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('publicProfiles');

  static Stream<PublicProfilesRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => PublicProfilesRecord.fromSnapshot(s));

  static Future<PublicProfilesRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => PublicProfilesRecord.fromSnapshot(s));

  static PublicProfilesRecord fromSnapshot(DocumentSnapshot snapshot) =>
      PublicProfilesRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static PublicProfilesRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      PublicProfilesRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'PublicProfilesRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is PublicProfilesRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createPublicProfilesRecordData({
  String? uid,
  String? handle,
  String? photoUrl,
  DateTime? memberSince,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'uid': uid,
      'handle': handle,
      'photo_url': photoUrl,
      'member_since': memberSince,
    }.withoutNulls,
  );

  return firestoreData;
}

class PublicProfilesRecordDocumentEquality
    implements Equality<PublicProfilesRecord> {
  const PublicProfilesRecordDocumentEquality();

  @override
  bool equals(PublicProfilesRecord? e1, PublicProfilesRecord? e2) {
    return e1?.uid == e2?.uid &&
        e1?.handle == e2?.handle &&
        e1?.photoUrl == e2?.photoUrl &&
        e1?.memberSince == e2?.memberSince;
  }

  @override
  int hash(PublicProfilesRecord? e) => const ListEquality()
      .hash([e?.uid, e?.handle, e?.photoUrl, e?.memberSince]);

  @override
  bool isValidKey(Object? o) => o is PublicProfilesRecord;
}
