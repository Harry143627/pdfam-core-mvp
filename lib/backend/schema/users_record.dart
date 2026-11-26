import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class UsersRecord extends FirestoreRecord {
  UsersRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "email" field.
  String? _email;
  String get email => _email ?? '';
  bool hasEmail() => _email != null;

  // "display_name" field.
  String? _displayName;
  String get displayName => _displayName ?? '';
  bool hasDisplayName() => _displayName != null;

  // "photo_url" field.
  String? _photoUrl;
  String get photoUrl => _photoUrl ?? '';
  bool hasPhotoUrl() => _photoUrl != null;

  // "uid" field.
  String? _uid;
  String get uid => _uid ?? '';
  bool hasUid() => _uid != null;

  // "created_time" field.
  DateTime? _createdTime;
  DateTime? get createdTime => _createdTime;
  bool hasCreatedTime() => _createdTime != null;

  // "phone_number" field.
  String? _phoneNumber;
  String get phoneNumber => _phoneNumber ?? '';
  bool hasPhoneNumber() => _phoneNumber != null;

  // "handle" field.
  String? _handle;
  String get handle => _handle ?? '';
  bool hasHandle() => _handle != null;

  // "financialActivation" field.
  bool? _financialActivation;
  bool get financialActivation => _financialActivation ?? false;
  bool hasFinancialActivation() => _financialActivation != null;

  // "user_id" field.
  String? _userId;
  String get userId => _userId ?? '';
  bool hasUserId() => _userId != null;

  // "user_handle" field.
  String? _userHandle;
  String get userHandle => _userHandle ?? '';
  bool hasUserHandle() => _userHandle != null;

  // "profile_image_url" field.
  String? _profileImageUrl;
  String get profileImageUrl => _profileImageUrl ?? '';
  bool hasProfileImageUrl() => _profileImageUrl != null;

  // "created_at" field.
  DateTime? _createdAt;
  DateTime? get createdAt => _createdAt;
  bool hasCreatedAt() => _createdAt != null;

  // "Financial_Activation_Enabled" field.
  bool? _financialActivationEnabled;
  bool get financialActivationEnabled => _financialActivationEnabled ?? false;
  bool hasFinancialActivationEnabled() => _financialActivationEnabled != null;

  // "savings_goal" field.
  double? _savingsGoal;
  double get savingsGoal => _savingsGoal ?? 0.0;
  bool hasSavingsGoal() => _savingsGoal != null;

  // "savings_total" field.
  double? _savingsTotal;
  double get savingsTotal => _savingsTotal ?? 0.0;
  bool hasSavingsTotal() => _savingsTotal != null;

  // "verified_beneficiary" field.
  bool? _verifiedBeneficiary;
  bool get verifiedBeneficiary => _verifiedBeneficiary ?? false;
  bool hasVerifiedBeneficiary() => _verifiedBeneficiary != null;

  // "is_admin" field.
  bool? _isAdmin;
  bool get isAdmin => _isAdmin ?? false;
  bool hasIsAdmin() => _isAdmin != null;

  // "is_host" field.
  bool? _isHost;
  bool get isHost => _isHost ?? false;
  bool hasIsHost() => _isHost != null;

  // "roundup_enabled" field.
  bool? _roundupEnabled;
  bool get roundupEnabled => _roundupEnabled ?? false;
  bool hasRoundupEnabled() => _roundupEnabled != null;

  // "roundup_paused" field.
  bool? _roundupPaused;
  bool get roundupPaused => _roundupPaused ?? false;
  bool hasRoundupPaused() => _roundupPaused != null;

  // "roundup_daily_limit_cents" field.
  int? _roundupDailyLimitCents;
  int get roundupDailyLimitCents => _roundupDailyLimitCents ?? 0;
  bool hasRoundupDailyLimitCents() => _roundupDailyLimitCents != null;

  // "roundup_weekly_limit_cents" field.
  int? _roundupWeeklyLimitCents;
  int get roundupWeeklyLimitCents => _roundupWeeklyLimitCents ?? 0;
  bool hasRoundupWeeklyLimitCents() => _roundupWeeklyLimitCents != null;

  // "roundup_total_cents" field.
  int? _roundupTotalCents;
  int get roundupTotalCents => _roundupTotalCents ?? 0;
  bool hasRoundupTotalCents() => _roundupTotalCents != null;

  // "roundup_week_cents" field.
  int? _roundupWeekCents;
  int get roundupWeekCents => _roundupWeekCents ?? 0;
  bool hasRoundupWeekCents() => _roundupWeekCents != null;

  // "roundup_last_sync" field.
  DateTime? _roundupLastSync;
  DateTime? get roundupLastSync => _roundupLastSync;
  bool hasRoundupLastSync() => _roundupLastSync != null;

  void _initializeFields() {
    _email = snapshotData['email'] as String?;
    _displayName = snapshotData['display_name'] as String?;
    _photoUrl = snapshotData['photo_url'] as String?;
    _uid = snapshotData['uid'] as String?;
    _createdTime = snapshotData['created_time'] as DateTime?;
    _phoneNumber = snapshotData['phone_number'] as String?;
    _handle = snapshotData['handle'] as String?;
    _financialActivation = snapshotData['financialActivation'] as bool?;
    _userId = snapshotData['user_id'] as String?;
    _userHandle = snapshotData['user_handle'] as String?;
    _profileImageUrl = snapshotData['profile_image_url'] as String?;
    _createdAt = snapshotData['created_at'] as DateTime?;
    _financialActivationEnabled =
        snapshotData['Financial_Activation_Enabled'] as bool?;
    _savingsGoal = castToType<double>(snapshotData['savings_goal']);
    _savingsTotal = castToType<double>(snapshotData['savings_total']);
    _verifiedBeneficiary = snapshotData['verified_beneficiary'] as bool?;
    _isAdmin = snapshotData['is_admin'] as bool?;
    _isHost = snapshotData['is_host'] as bool?;
    _roundupEnabled = snapshotData['roundup_enabled'] as bool?;
    _roundupPaused = snapshotData['roundup_paused'] as bool?;
    _roundupDailyLimitCents =
        castToType<int>(snapshotData['roundup_daily_limit_cents']);
    _roundupWeeklyLimitCents =
        castToType<int>(snapshotData['roundup_weekly_limit_cents']);
    _roundupTotalCents = castToType<int>(snapshotData['roundup_total_cents']);
    _roundupWeekCents = castToType<int>(snapshotData['roundup_week_cents']);
    _roundupLastSync = snapshotData['roundup_last_sync'] as DateTime?;
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('users');

  static Stream<UsersRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => UsersRecord.fromSnapshot(s));

  static Future<UsersRecord> getDocumentOnce(DocumentReference ref) =>
      ref.get().then((s) => UsersRecord.fromSnapshot(s));

  static UsersRecord fromSnapshot(DocumentSnapshot snapshot) => UsersRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static UsersRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      UsersRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'UsersRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is UsersRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createUsersRecordData({
  String? email,
  String? displayName,
  String? photoUrl,
  String? uid,
  DateTime? createdTime,
  String? phoneNumber,
  String? handle,
  bool? financialActivation,
  String? userId,
  String? userHandle,
  String? profileImageUrl,
  DateTime? createdAt,
  bool? financialActivationEnabled,
  double? savingsGoal,
  double? savingsTotal,
  bool? verifiedBeneficiary,
  bool? isAdmin,
  bool? isHost,
  bool? roundupEnabled,
  bool? roundupPaused,
  int? roundupDailyLimitCents,
  int? roundupWeeklyLimitCents,
  int? roundupTotalCents,
  int? roundupWeekCents,
  DateTime? roundupLastSync,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'email': email,
      'display_name': displayName,
      'photo_url': photoUrl,
      'uid': uid,
      'created_time': createdTime,
      'phone_number': phoneNumber,
      'handle': handle,
      'financialActivation': financialActivation,
      'user_id': userId,
      'user_handle': userHandle,
      'profile_image_url': profileImageUrl,
      'created_at': createdAt,
      'Financial_Activation_Enabled': financialActivationEnabled,
      'savings_goal': savingsGoal,
      'savings_total': savingsTotal,
      'verified_beneficiary': verifiedBeneficiary,
      'is_admin': isAdmin,
      'is_host': isHost,
      'roundup_enabled': roundupEnabled,
      'roundup_paused': roundupPaused,
      'roundup_daily_limit_cents': roundupDailyLimitCents,
      'roundup_weekly_limit_cents': roundupWeeklyLimitCents,
      'roundup_total_cents': roundupTotalCents,
      'roundup_week_cents': roundupWeekCents,
      'roundup_last_sync': roundupLastSync,
    }.withoutNulls,
  );

  return firestoreData;
}

class UsersRecordDocumentEquality implements Equality<UsersRecord> {
  const UsersRecordDocumentEquality();

  @override
  bool equals(UsersRecord? e1, UsersRecord? e2) {
    return e1?.email == e2?.email &&
        e1?.displayName == e2?.displayName &&
        e1?.photoUrl == e2?.photoUrl &&
        e1?.uid == e2?.uid &&
        e1?.createdTime == e2?.createdTime &&
        e1?.phoneNumber == e2?.phoneNumber &&
        e1?.handle == e2?.handle &&
        e1?.financialActivation == e2?.financialActivation &&
        e1?.userId == e2?.userId &&
        e1?.userHandle == e2?.userHandle &&
        e1?.profileImageUrl == e2?.profileImageUrl &&
        e1?.createdAt == e2?.createdAt &&
        e1?.financialActivationEnabled == e2?.financialActivationEnabled &&
        e1?.savingsGoal == e2?.savingsGoal &&
        e1?.savingsTotal == e2?.savingsTotal &&
        e1?.verifiedBeneficiary == e2?.verifiedBeneficiary &&
        e1?.isAdmin == e2?.isAdmin &&
        e1?.isHost == e2?.isHost &&
        e1?.roundupEnabled == e2?.roundupEnabled &&
        e1?.roundupPaused == e2?.roundupPaused &&
        e1?.roundupDailyLimitCents == e2?.roundupDailyLimitCents &&
        e1?.roundupWeeklyLimitCents == e2?.roundupWeeklyLimitCents &&
        e1?.roundupTotalCents == e2?.roundupTotalCents &&
        e1?.roundupWeekCents == e2?.roundupWeekCents &&
        e1?.roundupLastSync == e2?.roundupLastSync;
  }

  @override
  int hash(UsersRecord? e) => const ListEquality().hash([
        e?.email,
        e?.displayName,
        e?.photoUrl,
        e?.uid,
        e?.createdTime,
        e?.phoneNumber,
        e?.handle,
        e?.financialActivation,
        e?.userId,
        e?.userHandle,
        e?.profileImageUrl,
        e?.createdAt,
        e?.financialActivationEnabled,
        e?.savingsGoal,
        e?.savingsTotal,
        e?.verifiedBeneficiary,
        e?.isAdmin,
        e?.isHost,
        e?.roundupEnabled,
        e?.roundupPaused,
        e?.roundupDailyLimitCents,
        e?.roundupWeeklyLimitCents,
        e?.roundupTotalCents,
        e?.roundupWeekCents,
        e?.roundupLastSync
      ]);

  @override
  bool isValidKey(Object? o) => o is UsersRecord;
}
