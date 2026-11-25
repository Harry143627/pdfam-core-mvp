import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class LoveTokensRecord extends FirestoreRecord {
  LoveTokensRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "sender_uid" field.
  String? _senderUid;
  String get senderUid => _senderUid ?? '';
  bool hasSenderUid() => _senderUid != null;

  // "recipient_uid" field.
  String? _recipientUid;
  String get recipientUid => _recipientUid ?? '';
  bool hasRecipientUid() => _recipientUid != null;

  // "participants" field.
  List<String>? _participants;
  List<String> get participants => _participants ?? const [];
  bool hasParticipants() => _participants != null;

  // "sender_handle" field.
  String? _senderHandle;
  String get senderHandle => _senderHandle ?? '';
  bool hasSenderHandle() => _senderHandle != null;

  // "recipient_handle" field.
  String? _recipientHandle;
  String get recipientHandle => _recipientHandle ?? '';
  bool hasRecipientHandle() => _recipientHandle != null;

  // "amount_cents" field.
  int? _amountCents;
  int get amountCents => _amountCents ?? 0;
  bool hasAmountCents() => _amountCents != null;

  // "fee_cents" field.
  int? _feeCents;
  int get feeCents => _feeCents ?? 0;
  bool hasFeeCents() => _feeCents != null;

  // "net_cents" field.
  int? _netCents;
  int get netCents => _netCents ?? 0;
  bool hasNetCents() => _netCents != null;

  // "charge_cents" field.
  int? _chargeCents;
  int get chargeCents => _chargeCents ?? 0;
  bool hasChargeCents() => _chargeCents != null;

  // "donor_covers_fee" field.
  bool? _donorCoversFee;
  bool get donorCoversFee => _donorCoversFee ?? false;
  bool hasDonorCoversFee() => _donorCoversFee != null;

  // "note" field.
  String? _note;
  String get note => _note ?? '';
  bool hasNote() => _note != null;

  // "status" field.
  String? _status;
  String get status => _status ?? '';
  bool hasStatus() => _status != null;

  // "checkout_session_id" field.
  String? _checkoutSessionId;
  String get checkoutSessionId => _checkoutSessionId ?? '';
  bool hasCheckoutSessionId() => _checkoutSessionId != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  // "completed_at" field.
  DateTime? _completedAt;
  DateTime? get completedAt => _completedAt;
  bool hasCompletedAt() => _completedAt != null;

  // "live_session_id" field.
  String? _liveSessionId;
  String get liveSessionId => _liveSessionId ?? '';
  bool hasLiveSessionId() => _liveSessionId != null;

  void _initializeFields() {
    _senderUid = snapshotData['sender_uid'] as String?;
    _recipientUid = snapshotData['recipient_uid'] as String?;
    _participants = getDataList(snapshotData['participants']);
    _senderHandle = snapshotData['sender_handle'] as String?;
    _recipientHandle = snapshotData['recipient_handle'] as String?;
    _amountCents = castToType<int>(snapshotData['amount_cents']);
    _feeCents = castToType<int>(snapshotData['fee_cents']);
    _netCents = castToType<int>(snapshotData['net_cents']);
    _chargeCents = castToType<int>(snapshotData['charge_cents']);
    _donorCoversFee = snapshotData['donor_covers_fee'] as bool?;
    _note = snapshotData['note'] as String?;
    _status = snapshotData['status'] as String?;
    _checkoutSessionId = snapshotData['checkout_session_id'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
    _completedAt = snapshotData['completed_at'] as DateTime?;
    _liveSessionId = snapshotData['live_session_id'] as String?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('loveTokens');

  static Stream<LoveTokensRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => LoveTokensRecord.fromSnapshot(s));

  static Future<LoveTokensRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => LoveTokensRecord.fromSnapshot(s));

  static LoveTokensRecord fromSnapshot(DocumentSnapshot snapshot) =>
      LoveTokensRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static LoveTokensRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      LoveTokensRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'LoveTokensRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is LoveTokensRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createLoveTokensRecordData({
  String? senderUid,
  String? recipientUid,
  String? senderHandle,
  String? recipientHandle,
  int? amountCents,
  int? feeCents,
  int? netCents,
  int? chargeCents,
  bool? donorCoversFee,
  String? note,
  String? status,
  String? checkoutSessionId,
  DateTime? createdAt,
  DateTime? completedAt,
  String? liveSessionId,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'sender_uid': senderUid,
      'recipient_uid': recipientUid,
      'sender_handle': senderHandle,
      'recipient_handle': recipientHandle,
      'amount_cents': amountCents,
      'fee_cents': feeCents,
      'net_cents': netCents,
      'charge_cents': chargeCents,
      'donor_covers_fee': donorCoversFee,
      'note': note,
      'status': status,
      'checkout_session_id': checkoutSessionId,
      'created_at': createdAt,
      'completed_at': completedAt,
      'live_session_id': liveSessionId,
    }.withoutNulls,
  );

  return firestoreData;
}

class LoveTokensRecordDocumentEquality implements Equality<LoveTokensRecord> {
  const LoveTokensRecordDocumentEquality();

  @override
  bool equals(LoveTokensRecord? e1, LoveTokensRecord? e2) {
    const listEquality = ListEquality();
    return e1?.senderUid == e2?.senderUid &&
        e1?.recipientUid == e2?.recipientUid &&
        listEquality.equals(e1?.participants, e2?.participants) &&
        e1?.senderHandle == e2?.senderHandle &&
        e1?.recipientHandle == e2?.recipientHandle &&
        e1?.amountCents == e2?.amountCents &&
        e1?.feeCents == e2?.feeCents &&
        e1?.netCents == e2?.netCents &&
        e1?.chargeCents == e2?.chargeCents &&
        e1?.donorCoversFee == e2?.donorCoversFee &&
        e1?.note == e2?.note &&
        e1?.status == e2?.status &&
        e1?.checkoutSessionId == e2?.checkoutSessionId &&
        e1?.createdAt == e2?.createdAt &&
        e1?.completedAt == e2?.completedAt &&
        e1?.liveSessionId == e2?.liveSessionId;
  }

  @override
  int hash(LoveTokensRecord? e) => const ListEquality().hash([
        e?.senderUid,
        e?.recipientUid,
        const ListEquality().hash(e?.participants),
        e?.senderHandle,
        e?.recipientHandle,
        e?.amountCents,
        e?.feeCents,
        e?.netCents,
        e?.chargeCents,
        e?.donorCoversFee,
        e?.note,
        e?.status,
        e?.checkoutSessionId,
        e?.createdAt,
        e?.completedAt,
        e?.liveSessionId
      ]);

  @override
  bool isValidKey(Object? o) => o is LoveTokensRecord;
}
