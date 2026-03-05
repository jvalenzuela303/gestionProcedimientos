import 'package:equatable/equatable.dart';

/// Clinical record type classification.
enum ClinicalRecordType {
  consultation,
  labResult,
  imaging,
  surgical,
  note,
  vitals,
}

/// Vital signs sub-entity embedded within a vitals record.
class VitalSigns extends Equatable {
  final double? systolicBp;
  final double? diastolicBp;
  final double? heartRateBpm;
  final double? oxygenSaturation;
  final double? temperatureCelsius;
  final double? glucoseMgDl;
  final double? weightKg;

  const VitalSigns({
    this.systolicBp,
    this.diastolicBp,
    this.heartRateBpm,
    this.oxygenSaturation,
    this.temperatureCelsius,
    this.glucoseMgDl,
    this.weightKg,
  });

  @override
  List<Object?> get props => [
        systolicBp, diastolicBp, heartRateBpm,
        oxygenSaturation, temperatureCelsius,
        glucoseMgDl, weightKg,
      ];
}

/// Domain entity for a clinical record entry.
///
/// The [content] field holds the decrypted full text of the record.
/// The [attachments] list holds URLs or local file paths.
class ClinicalRecordEntity extends Equatable {
  final String id;
  final String patientId;
  final ClinicalRecordType recordType;
  final String content;
  final String? summary;
  final List<String> attachments;
  final String? createdByDoctorId;
  final VitalSigns? vitalSigns;
  final DateTime recordDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int versionNumber;

  const ClinicalRecordEntity({
    required this.id,
    required this.patientId,
    required this.recordType,
    required this.content,
    this.summary,
    this.attachments = const [],
    this.createdByDoctorId,
    this.vitalSigns,
    required this.recordDate,
    required this.createdAt,
    required this.updatedAt,
    this.versionNumber = 1,
  });

  String get recordTypeLabel {
    switch (recordType) {
      case ClinicalRecordType.consultation:
        return 'Consulta';
      case ClinicalRecordType.labResult:
        return 'Laboratorio';
      case ClinicalRecordType.imaging:
        return 'Imagenologia';
      case ClinicalRecordType.surgical:
        return 'Quirurgico';
      case ClinicalRecordType.note:
        return 'Nota';
      case ClinicalRecordType.vitals:
        return 'Signos Vitales';
    }
  }

  @override
  List<Object?> get props => [
        id, patientId, recordType, content, summary,
        attachments, createdByDoctorId, vitalSigns,
        recordDate, createdAt, updatedAt, versionNumber,
      ];
}
