import 'dart:async';

import 'package:collection/collection.dart';

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class PartnerDirectoryRecord extends FirestoreRecord {
  PartnerDirectoryRecord._(
    DocumentReference reference,
    Map<String, dynamic> data,
  ) : super(reference, data) {
    _initializeFields();
  }

  // "name" field.
  String? _name;
  String get name => _name ?? '';
  bool hasName() => _name != null;

  // "category" field.
  String? _category;
  String get category => _category ?? '';
  bool hasCategory() => _category != null;

  // "description" field.
  String? _description;
  String get description => _description ?? '';
  bool hasDescription() => _description != null;

  // "phone" field.
  String? _phone;
  String get phone => _phone ?? '';
  bool hasPhone() => _phone != null;

  // "website" field.
  String? _website;
  String get website => _website ?? '';
  bool hasWebsite() => _website != null;

  // "city" field.
  String? _city;
  String get city => _city ?? '';
  bool hasCity() => _city != null;

  // "state" field.
  String? _state;
  String get state => _state ?? '';
  bool hasState() => _state != null;

  // "is_national" field.
  bool? _isNational;
  bool get isNational => _isNational ?? false;
  bool hasIsNational() => _isNational != null;

  // "is_verified" field.
  bool? _isVerified;
  bool get isVerified => _isVerified ?? false;
  bool hasIsVerified() => _isVerified != null;

  // "is_active" field.
  bool? _isActive;
  bool get isActive => _isActive ?? false;
  bool hasIsActive() => _isActive != null;

  // "sort_order" field.
  int? _sortOrder;
  int get sortOrder => _sortOrder ?? 0;
  bool hasSortOrder() => _sortOrder != null;

  void _initializeFields() {
    _name = snapshotData['name'] as String?;
    _category = snapshotData['category'] as String?;
    _description = snapshotData['description'] as String?;
    _phone = snapshotData['phone'] as String?;
    _website = snapshotData['website'] as String?;
    _city = snapshotData['city'] as String?;
    _state = snapshotData['state'] as String?;
    _isNational = snapshotData['is_national'] as bool?;
    _isVerified = snapshotData['is_verified'] as bool?;
    _isActive = snapshotData['is_active'] as bool?;
    _sortOrder = castToType<int>(snapshotData['sort_order']);
  }

  static CollectionReference get collection =>
      FirebaseFirestore.instance.collection('partnerDirectory');

  static Stream<PartnerDirectoryRecord> getDocument(DocumentReference ref) =>
      ref.snapshots().map((s) => PartnerDirectoryRecord.fromSnapshot(s));

  static Future<PartnerDirectoryRecord> getDocumentOnce(
          DocumentReference ref) =>
      ref.get().then((s) => PartnerDirectoryRecord.fromSnapshot(s));

  static PartnerDirectoryRecord fromSnapshot(DocumentSnapshot snapshot) =>
      PartnerDirectoryRecord._(
        snapshot.reference,
        mapFromFirestore(snapshot.data() as Map<String, dynamic>),
      );

  static PartnerDirectoryRecord getDocumentFromData(
    Map<String, dynamic> data,
    DocumentReference reference,
  ) =>
      PartnerDirectoryRecord._(reference, mapFromFirestore(data));

  @override
  String toString() =>
      'PartnerDirectoryRecord(reference: ${reference.path}, data: $snapshotData)';

  @override
  int get hashCode => reference.path.hashCode;

  @override
  bool operator ==(other) =>
      other is PartnerDirectoryRecord && reference.path == other.reference.path;
}

Map<String, dynamic> createPartnerDirectoryRecordData({
  String? name,
  String? category,
  String? description,
  String? phone,
  String? website,
  String? city,
  String? state,
  bool? isNational,
  bool? isVerified,
  bool? isActive,
  int? sortOrder,
}) {
  final firestoreData = mapToFirestore(
    <String, dynamic>{
      'name': name,
      'category': category,
      'description': description,
      'phone': phone,
      'website': website,
      'city': city,
      'state': state,
      'is_national': isNational,
      'is_verified': isVerified,
      'is_active': isActive,
      'sort_order': sortOrder,
    }.withoutNulls,
  );

  return firestoreData;
}

class PartnerDirectoryRecordDocumentEquality
    implements Equality<PartnerDirectoryRecord> {
  const PartnerDirectoryRecordDocumentEquality();

  @override
  bool equals(PartnerDirectoryRecord? e1, PartnerDirectoryRecord? e2) {
    return e1?.name == e2?.name &&
        e1?.category == e2?.category &&
        e1?.description == e2?.description &&
        e1?.phone == e2?.phone &&
        e1?.website == e2?.website &&
        e1?.city == e2?.city &&
        e1?.state == e2?.state &&
        e1?.isNational == e2?.isNational &&
        e1?.isVerified == e2?.isVerified &&
        e1?.isActive == e2?.isActive &&
        e1?.sortOrder == e2?.sortOrder;
  }

  @override
  int hash(PartnerDirectoryRecord? e) => const ListEquality().hash([
        e?.name,
        e?.category,
        e?.description,
        e?.phone,
        e?.website,
        e?.city,
        e?.state,
        e?.isNational,
        e?.isVerified,
        e?.isActive,
        e?.sortOrder
      ]);

  @override
  bool isValidKey(Object? o) => o is PartnerDirectoryRecord;
}
