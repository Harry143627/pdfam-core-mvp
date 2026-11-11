import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class BeneficiariesRecord extends FirestoreRecord {
  BeneficiariesRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "beneficiary_id" field.
  String? _beneficiaryId;
  String get beneficiaryId => _beneficiaryId ?? '';
  bool hasBeneficiaryId() => _beneficiaryId != null;

  // "legal_fullname" field.
  String? _legalFullname;
  String get legalFullname => _legalFullname ?? '';
  bool hasLegalFullname() => _legalFullname != null;

  // "routing_number" field.
  String? _routingNumber;
  String get routingNumber => _routingNumber ?? '';
  bool hasRoutingNumber() => _routingNumber != null;

  // "account_number" field.
  DateTime? _accountNumber;
  DateTime? get accountNumber => _accountNumber;
  bool hasAccountNumber() => _accountNumber != null;

  // "insurance_policy_id" field.
  String? _insurancePolicyId;
  String get insurancePolicyId => _insurancePolicyId ?? '';
  bool hasInsurancePolicyId() => _insurancePolicyId != null;

  // "current_trust_balance" field.
  double? _currentTrustBalance;
  double get currentTrustBalance => _currentTrustBalance ?? 0.0;
  bool hasCurrentTrustBalance() => _currentTrustBalance != null;

  void _initializeFields() {
    _beneficiaryId = snapshotData['beneficiary_id'] as String?;
    _legalFullname = snapshotData['legal_fullname'] as String?;
    _routingNumber = snapshotData['routing_number'] as String?;
    _accountNumber = snapshotData['account_number'] as DateTime?;
    _insurancePolicyId = snapshotData['insurance_policy_id'] as String?;
    _currentTrustBalance =
        castToType<double>(snapshotData['current_trust_balance']);
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('beneficiaries');

  static Stream<BeneficiariesRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => BeneficiariesRecord.fromSnapshot(s));

  static Future<BeneficiariesRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => BeneficiariesRecord.fromSnapshot(s));

  static BeneficiariesRecord fromSnapshot(DocumentSnapshot snapshot) =>
      BeneficiariesRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static BeneficiariesRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      BeneficiariesRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'BeneficiariesRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is BeneficiariesRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createBeneficiariesRecordData({
  String? beneficiaryId,
  String? legalFullname,
  String? routingNumber,
  DateTime? accountNumber,
  String? insurancePolicyId,
  double? currentTrustBalance,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'beneficiary_id': beneficiaryId,
      'legal_fullname': legalFullname,
      'routing_number': routingNumber,
      'account_number': accountNumber,
      'insurance_policy_id': insurancePolicyId,
      'current_trust_balance': currentTrustBalance,
    }.withoutNulls,
  );

  return firestoreData;
}

class BeneficiariesRecordDocumentEquality
    implements Equality<BeneficiariesRecord> {
  const BeneficiariesRecordDocumentEquality();

  @override
  bool equals(BeneficiariesRecord? e1, BeneficiariesRecord? e2) {
    return e1?.beneficiaryId == e2?.beneficiaryId &&
        e1?.legalFullname == e2?.legalFullname &&
        e1?.routingNumber == e2?.routingNumber &&
        e1?.accountNumber == e2?.accountNumber &&
        e1?.insurancePolicyId == e2?.insurancePolicyId &&
        e1?.currentTrustBalance == e2?.currentTrustBalance;
  }

  @override
  int hash(BeneficiariesRecord? e) => const ListEquality().hash([
        e?.beneficiaryId,
        e?.legalFullname,
        e?.routingNumber,
        e?.accountNumber,
        e?.insurancePolicyId,
        e?.currentTrustBalance
      ]);

  @override
  bool isValidKey(Object? o) => o is BeneficiariesRecord;
}
