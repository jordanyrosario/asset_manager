import 'asset_state.dart';

class Asset {
  Asset({
    required this.id,
    required this.barcode,
    required this.state,
    this.location,
    this.notes,
    this.photoPath,
    DateTime? lastModified,
  }) : lastModified = lastModified ?? DateTime.now();

  final int id;
  final String barcode;
  final AssetState state;
  final String? location;
  final String? notes;
  final String? photoPath;
  final DateTime lastModified;

  Asset copyWith({
    int? id,
    String? barcode,
    AssetState? state,
    String? location,
    String? notes,
    String? photoPath,
    DateTime? lastModified,
  }) {
    return Asset(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      state: state ?? this.state,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      photoPath: photoPath ?? this.photoPath,
      lastModified: lastModified ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'barcode': barcode,
      'state': state.name,
      'location': location,
      'notes': notes,
      'photo_path': photoPath,
      'last_modified': lastModified.toIso8601String(),
    };
  }

  factory Asset.fromMap(Map<String, dynamic> map) {
    return Asset(
      id: map['id'] as int,
      barcode: map['barcode'] as String,
      state: AssetState.fromDatabase(map['state'] as String),
      location: map['location'] as String?,
      notes: map['notes'] as String?,
      photoPath: map['photo_path'] as String?,
      lastModified: DateTime.parse(map['last_modified'] as String),
    );
  }
}
