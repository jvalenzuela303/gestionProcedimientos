import 'package:equatable/equatable.dart';

/// Domain entity representing a clinical center (hospital/clinic) in the platform.
class ClinicalCenterEntity extends Equatable {
  final String id;
  final String name;
  final String? taxId;
  final String? address;
  final String timeZone;
  final int maxDailySurgeries;
  final bool isActive;

  const ClinicalCenterEntity({
    required this.id,
    required this.name,
    this.taxId,
    this.address,
    required this.timeZone,
    required this.maxDailySurgeries,
    required this.isActive,
  });

  factory ClinicalCenterEntity.fromJson(Map<String, dynamic> json) =>
      ClinicalCenterEntity(
        id: json['id'] as String,
        name: json['name'] as String,
        taxId: json['taxId'] as String?,
        address: json['address'] as String?,
        timeZone: json['timeZone'] as String? ?? 'America/Santiago',
        maxDailySurgeries: json['maxDailySurgeries'] as int? ?? 5,
        isActive: json['isActive'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'taxId': taxId,
        'address': address,
        'timeZone': timeZone,
        'maxDailySurgeries': maxDailySurgeries,
        'isActive': isActive,
      };

  @override
  List<Object?> get props =>
      [id, name, taxId, address, timeZone, maxDailySurgeries, isActive];
}
