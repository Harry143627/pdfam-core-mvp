import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class SoundscapeTracksRecord extends FirestoreRecord {
  SoundscapeTracksRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "title" field.
  String? _title;
  String get title => _title ?? '';
  bool hasTitle() => _title != null;

  // "artist_label" field.
  String? _artistLabel;
  String get artistLabel => _artistLabel ?? '';
  bool hasArtistLabel() => _artistLabel != null;

  // "genre" field.
  String? _genre;
  String get genre => _genre ?? '';
  bool hasGenre() => _genre != null;

  // "audio_url" field.
  String? _audioUrl;
  String get audioUrl => _audioUrl ?? '';
  bool hasAudioUrl() => _audioUrl != null;

  // "kind" field.
  String? _kind;
  String get kind => _kind ?? '';
  bool hasKind() => _kind != null;

  // "layer_key" field.
  String? _layerKey;
  String get layerKey => _layerKey ?? '';
  bool hasLayerKey() => _layerKey != null;

  // "sort_order" field.
  int? _sortOrder;
  int get sortOrder => _sortOrder ?? 0;
  bool hasSortOrder() => _sortOrder != null;

  // "is_active" field.
  bool? _isActive;
  bool get isActive => _isActive ?? false;
  bool hasIsActive() => _isActive != null;

  void _initializeFields() {
    _title = snapshotData['title'] as String?;
    _artistLabel = snapshotData['artist_label'] as String?;
    _genre = snapshotData['genre'] as String?;
    _audioUrl = snapshotData['audio_url'] as String?;
    _kind = snapshotData['kind'] as String?;
    _layerKey = snapshotData['layer_key'] as String?;
    _sortOrder = castToType<int>(snapshotData['sort_order']);
    _isActive = snapshotData['is_active'] as bool?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('soundscapeTracks');

  static Stream<SoundscapeTracksRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => SoundscapeTracksRecord.fromSnapshot(s));

  static Future<SoundscapeTracksRecord> getDocumentOnce(
          DocumentReference ref) =>
      ref.get().then((s) => SoundscapeTracksRecord.fromSnapshot(s));

  static SoundscapeTracksRecord fromSnapshot(DocumentSnapshot snapshot) =>
      SoundscapeTracksRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static SoundscapeTracksRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      SoundscapeTracksRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'SoundscapeTracksRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is SoundscapeTracksRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createSoundscapeTracksRecordData({
  String? title,
  String? artistLabel,
  String? genre,
  String? audioUrl,
  String? kind,
  String? layerKey,
  int? sortOrder,
  bool? isActive,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'title': title,
      'artist_label': artistLabel,
      'genre': genre,
      'audio_url': audioUrl,
      'kind': kind,
      'layer_key': layerKey,
      'sort_order': sortOrder,
      'is_active': isActive,
    }.withoutNulls,
  );

  return firestoreData;
}

class SoundscapeTracksRecordDocumentEquality
    implements Equality<SoundscapeTracksRecord> {
  const SoundscapeTracksRecordDocumentEquality();

  @override
  bool equals(SoundscapeTracksRecord? e1, SoundscapeTracksRecord? e2) {
    return e1?.title == e2?.title &&
        e1?.artistLabel == e2?.artistLabel &&
        e1?.genre == e2?.genre &&
        e1?.audioUrl == e2?.audioUrl &&
        e1?.kind == e2?.kind &&
        e1?.layerKey == e2?.layerKey &&
        e1?.sortOrder == e2?.sortOrder &&
        e1?.isActive == e2?.isActive;
  }

  @override
  int hash(SoundscapeTracksRecord? e) => const ListEquality().hash([
        e?.title,
        e?.artistLabel,
        e?.genre,
        e?.audioUrl,
        e?.kind,
        e?.layerKey,
        e?.sortOrder,
        e?.isActive
      ]);

  @override
  bool isValidKey(Object? o) => o is SoundscapeTracksRecord;
}
