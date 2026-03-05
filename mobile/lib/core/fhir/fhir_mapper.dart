import 'package:uuid/uuid.dart';

// ---------------------------------------------------------------------------
// Domain entity stubs — replace with actual imports once feature dirs exist.
// These interfaces match the data shape used by the backend Java domain layer.
// ---------------------------------------------------------------------------

/// Minimal contract for FHIR export. Replace with real entity imports.
abstract class FhirExportablePatient {
  String get id;
  String get fullName; // decrypted at presentation layer
  String get email;
  String? get phone;
  DateTime? get dateOfBirth;
  double? get bmi;
  double? get weightKg;
  double? get heightCm;
  String get candidacyStatus;
  String get lifecycleStage;
}

abstract class FhirExportableFollowup {
  String get id;
  String get patientId;
  double? get weightKg;
  double? get bmi;
  int? get systolicBp;
  int? get diastolicBp;
  int? get heartRate;
  double? get oxygenSaturation;
  DateTime get recordedAt;
}

// ---------------------------------------------------------------------------
// FHIR R4 Mapper
// ---------------------------------------------------------------------------

/// Maps bariatric domain entities to FHIR R4 JSON structures.
///
/// Supported resource types:
/// - Patient (with bariatric-specific extensions)
/// - Observation (VitalSigns: weight, BMI, blood pressure, heart rate, SpO2)
/// - Bundle (document type, wrapping Patient + Observations)
///
/// LOINC codes used:
/// - Weight:             29463-7
/// - BMI:                39156-5
/// - Systolic BP:        8480-6
/// - Diastolic BP:       8462-4
/// - Blood pressure:     85354-9 (component observation)
/// - Heart rate:         8867-4
/// - Oxygen saturation:  2708-6
///
/// Reference: https://www.hl7.org/fhir/R4/
class FhirMapper {
  final Uuid _uuid;
  static const String _fhirBaseUrl = 'https://bariatric-platform.local/fhir/r4';

  FhirMapper({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  // ---------------------------------------------------------------------------
  // Patient → FHIR Patient
  // ---------------------------------------------------------------------------

  /// Converts a [FhirExportablePatient] to a FHIR R4 Patient JSON object.
  ///
  /// Extensions added:
  /// - BMI (LOINC 39156-5)
  /// - Candidacy status (custom bariatric extension)
  /// - Lifecycle stage (custom bariatric extension)
  Map<String, dynamic> patientToFhir(FhirExportablePatient patient) {
    final nameParts = patient.fullName.trim().split(' ');
    final familyName = nameParts.length > 1 ? nameParts.last : nameParts.first;
    final givenNames =
        nameParts.length > 1 ? nameParts.sublist(0, nameParts.length - 1) : [];

    return {
      'resourceType': 'Patient',
      'id': patient.id,
      'meta': {
        'profile': [
          'http://hl7.org/fhir/StructureDefinition/Patient',
        ],
        'lastUpdated': DateTime.now().toUtc().toIso8601String(),
      },
      'identifier': [
        {
          'use': 'official',
          'system': 'urn:bariatric:patient',
          'value': patient.id,
        }
      ],
      'name': [
        {
          'use': 'official',
          'family': familyName,
          'given': givenNames.map((n) => n.toString()).toList(),
        }
      ],
      if (patient.dateOfBirth != null)
        'birthDate': _formatDate(patient.dateOfBirth!),
      'telecom': [
        {
          'system': 'email',
          'value': patient.email,
          'use': 'home',
        },
        if (patient.phone != null)
          {
            'system': 'phone',
            'value': patient.phone,
            'use': 'mobile',
          },
      ],
      'extension': [
        // BMI extension (LOINC 39156-5).
        if (patient.bmi != null)
          {
            'url': '$_fhirBaseUrl/StructureDefinition/bariatric-bmi',
            'valueQuantity': {
              'value': patient.bmi,
              'unit': 'kg/m2',
              'system': 'http://unitsofmeasure.org',
              'code': 'kg/m2',
            },
            '_code': {
              'coding': [
                {
                  'system': 'http://loinc.org',
                  'code': '39156-5',
                  'display': 'Body mass index (BMI) [Ratio]',
                }
              ]
            },
          },
        // Candidacy status extension.
        {
          'url':
              '$_fhirBaseUrl/StructureDefinition/bariatric-candidacy-status',
          'valueCode': patient.candidacyStatus,
        },
        // Lifecycle stage extension.
        {
          'url':
              '$_fhirBaseUrl/StructureDefinition/bariatric-lifecycle-stage',
          'valueCode': patient.lifecycleStage,
        },
      ],
    };
  }

  // ---------------------------------------------------------------------------
  // FollowUp → FHIR Observation bundle
  // ---------------------------------------------------------------------------

  /// Converts a [FhirExportableFollowup] to a FHIR R4 Observation.
  ///
  /// Each vital sign becomes a separate Observation resource with:
  /// - status: final
  /// - category: vital-signs
  /// - code: LOINC
  /// - subject: reference to Patient
  Map<String, dynamic> followupToObservation(
      FhirExportableFollowup followup) {
    final observations = <Map<String, dynamic>>[];

    // Weight.
    if (followup.weightKg != null) {
      observations.add(_buildQuantityObservation(
        id: _uuid.v4(),
        patientId: followup.patientId,
        loincCode: '29463-7',
        loincDisplay: 'Body weight',
        value: followup.weightKg!,
        unit: 'kg',
        ucumCode: 'kg',
        effectiveDate: followup.recordedAt,
      ));
    }

    // BMI.
    if (followup.bmi != null) {
      observations.add(_buildQuantityObservation(
        id: _uuid.v4(),
        patientId: followup.patientId,
        loincCode: '39156-5',
        loincDisplay: 'Body mass index (BMI) [Ratio]',
        value: followup.bmi!,
        unit: 'kg/m2',
        ucumCode: 'kg/m2',
        effectiveDate: followup.recordedAt,
      ));
    }

    // Blood pressure (panel observation with components).
    if (followup.systolicBp != null || followup.diastolicBp != null) {
      observations.add(
        _buildBloodPressureObservation(
          id: _uuid.v4(),
          patientId: followup.patientId,
          systolic: followup.systolicBp,
          diastolic: followup.diastolicBp,
          effectiveDate: followup.recordedAt,
        ),
      );
    }

    // Heart rate.
    if (followup.heartRate != null) {
      observations.add(_buildQuantityObservation(
        id: _uuid.v4(),
        patientId: followup.patientId,
        loincCode: '8867-4',
        loincDisplay: 'Heart rate',
        value: followup.heartRate!.toDouble(),
        unit: '/min',
        ucumCode: '/min',
        effectiveDate: followup.recordedAt,
      ));
    }

    // Oxygen saturation.
    if (followup.oxygenSaturation != null) {
      observations.add(_buildQuantityObservation(
        id: _uuid.v4(),
        patientId: followup.patientId,
        loincCode: '2708-6',
        loincDisplay: 'Oxygen saturation in Arterial blood',
        value: followup.oxygenSaturation!,
        unit: '%',
        ucumCode: '%',
        effectiveDate: followup.recordedAt,
      ));
    }

    // Return as a mini Bundle entry list — caller assembles the full Bundle.
    if (observations.length == 1) return observations.first;

    return {
      'resourceType': 'Bundle',
      'id': _uuid.v4(),
      'type': 'collection',
      'entry': observations.map((obs) => {'resource': obs}).toList(),
    };
  }

  // ---------------------------------------------------------------------------
  // Full FHIR document Bundle export
  // ---------------------------------------------------------------------------

  /// Creates a FHIR R4 document Bundle for a patient, including all
  /// provided followups as Observations.
  ///
  /// Bundle type: document
  /// First entry: Composition (required for document bundles)
  /// Subsequent entries: Patient + Observations
  Map<String, dynamic> exportToFhirBundle({
    required FhirExportablePatient patient,
    required List<FhirExportableFollowup> followups,
  }) {
    final bundleId = _uuid.v4();
    final compositionId = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();

    // Build Patient resource.
    final patientResource = patientToFhir(patient);

    // Build Observation resources.
    final observationEntries = <Map<String, dynamic>>[];
    for (final followup in followups) {
      final obsResult = followupToObservation(followup);
      if (obsResult['resourceType'] == 'Bundle') {
        // Unwrap collection bundle entries.
        final entries = obsResult['entry'] as List;
        for (final entry in entries) {
          observationEntries.add({'resource': entry['resource']});
        }
      } else {
        observationEntries.add({'resource': obsResult});
      }
    }

    // Composition resource (required for document Bundle).
    final composition = {
      'resourceType': 'Composition',
      'id': compositionId,
      'status': 'final',
      'type': {
        'coding': [
          {
            'system': 'http://loinc.org',
            'code': '34117-2',
            'display': 'History and physical note',
          }
        ]
      },
      'subject': {'reference': 'Patient/${patient.id}'},
      'date': now,
      'author': [
        {
          'display': 'Bariatric Platform - Mobile App',
          'identifier': {
            'system': 'urn:bariatric:app',
            'value': 'mobile-export-v3',
          }
        }
      ],
      'title': 'Exportacion FHIR - Paciente ${patient.id}',
      'section': [
        {
          'title': 'Signos vitales y seguimiento',
          'code': {
            'coding': [
              {
                'system': 'http://loinc.org',
                'code': '8716-3',
                'display': 'Vital signs',
              }
            ]
          },
          'entry': observationEntries
              .map((e) =>
                  {'reference': '${e['resource']['resourceType']}/${e['resource']['id']}'})
              .toList(),
        }
      ],
    };

    return {
      'resourceType': 'Bundle',
      'id': bundleId,
      'meta': {
        'lastUpdated': now,
        'profile': [
          'http://hl7.org/fhir/StructureDefinition/Bundle',
        ],
      },
      'identifier': {
        'system': 'urn:bariatric:export',
        'value': bundleId,
      },
      'type': 'document',
      'timestamp': now,
      'entry': [
        // Composition MUST be first entry in a document Bundle.
        {'fullUrl': 'urn:uuid:$compositionId', 'resource': composition},
        {
          'fullUrl': 'urn:uuid:${patient.id}',
          'resource': patientResource,
        },
        ...observationEntries.map((e) => {
              'fullUrl': 'urn:uuid:${e['resource']['id']}',
              ...e,
            }),
      ],
    };
  }

  // ---------------------------------------------------------------------------
  // Private observation builders
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _buildQuantityObservation({
    required String id,
    required String patientId,
    required String loincCode,
    required String loincDisplay,
    required double value,
    required String unit,
    required String ucumCode,
    required DateTime effectiveDate,
  }) {
    return {
      'resourceType': 'Observation',
      'id': id,
      'status': 'final',
      'category': [
        {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/observation-category',
              'code': 'vital-signs',
              'display': 'Vital Signs',
            }
          ]
        }
      ],
      'code': {
        'coding': [
          {
            'system': 'http://loinc.org',
            'code': loincCode,
            'display': loincDisplay,
          }
        ],
        'text': loincDisplay,
      },
      'subject': {'reference': 'Patient/$patientId'},
      'effectiveDateTime': effectiveDate.toIso8601String(),
      'valueQuantity': {
        'value': double.parse(value.toStringAsFixed(2)),
        'unit': unit,
        'system': 'http://unitsofmeasure.org',
        'code': ucumCode,
      },
    };
  }

  Map<String, dynamic> _buildBloodPressureObservation({
    required String id,
    required String patientId,
    int? systolic,
    int? diastolic,
    required DateTime effectiveDate,
  }) {
    final components = <Map<String, dynamic>>[];

    if (systolic != null) {
      components.add({
        'code': {
          'coding': [
            {
              'system': 'http://loinc.org',
              'code': '8480-6',
              'display': 'Systolic blood pressure',
            }
          ]
        },
        'valueQuantity': {
          'value': systolic,
          'unit': 'mmHg',
          'system': 'http://unitsofmeasure.org',
          'code': 'mm[Hg]',
        },
      });
    }

    if (diastolic != null) {
      components.add({
        'code': {
          'coding': [
            {
              'system': 'http://loinc.org',
              'code': '8462-4',
              'display': 'Diastolic blood pressure',
            }
          ]
        },
        'valueQuantity': {
          'value': diastolic,
          'unit': 'mmHg',
          'system': 'http://unitsofmeasure.org',
          'code': 'mm[Hg]',
        },
      });
    }

    return {
      'resourceType': 'Observation',
      'id': id,
      'status': 'final',
      'category': [
        {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/observation-category',
              'code': 'vital-signs',
              'display': 'Vital Signs',
            }
          ]
        }
      ],
      'code': {
        'coding': [
          {
            'system': 'http://loinc.org',
            'code': '85354-9',
            'display': 'Blood pressure panel with all children optional',
          }
        ],
        'text': 'Blood Pressure',
      },
      'subject': {'reference': 'Patient/$patientId'},
      'effectiveDateTime': effectiveDate.toIso8601String(),
      'component': components,
    };
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
