import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'fhir_mapper.dart';

/// Screen for exporting patient data as a FHIR R4 JSON Bundle.
///
/// Displays a formatted preview of the FHIR Bundle and provides:
/// - "Copiar JSON" to copy raw JSON to clipboard.
/// - "Compartir" to share the JSON file via the system share sheet.
///
/// TODO: Inject actual PatientEntity and FollowupEntities once feature
///       repositories are wired via DI.
class FhirExportScreen extends StatefulWidget {
  final String patientId;

  const FhirExportScreen({
    super.key,
    required this.patientId,
  });

  @override
  State<FhirExportScreen> createState() => _FhirExportScreenState();
}

class _FhirExportScreenState extends State<FhirExportScreen> {
  final FhirMapper _mapper = FhirMapper();
  Map<String, dynamic>? _bundle;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _buildExport();
  }

  Future<void> _buildExport() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // TODO: Replace stub data with actual repository calls.
      // final patientResult = await patientRepo.getPatientById(widget.patientId);
      // final followupsResult = await followupRepo.getFollowups(widget.patientId);

      final stubPatient = _StubPatient(id: widget.patientId);
      final bundle = _mapper.exportToFhirBundle(
        patient: stubPatient,
        followups: const [],
      );

      setState(() {
        _bundle = bundle;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al generar el Bundle FHIR: $e';
        _isLoading = false;
      });
    }
  }

  String get _prettyJson {
    if (_bundle == null) return '';
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(_bundle);
  }

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: _prettyJson));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('JSON copiado al portapapeles'),
          backgroundColor: Color(0xFF22C55E),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _shareBundle() async {
    // TODO: Integrate share_plus package for native share sheet.
    // await Share.share(_prettyJson, subject: 'FHIR Bundle - Paciente ${widget.patientId}');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Agrega share_plus al pubspec.yaml para habilitar compartir.',
          ),
          backgroundColor: Color(0xFFF59E0B),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text(
          'Exportar datos FHIR',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          if (!_isLoading && _bundle != null) ...[
            IconButton(
              icon: const Icon(Icons.copy_rounded),
              tooltip: 'Copiar JSON',
              onPressed: _copyToClipboard,
            ),
            IconButton(
              icon: const Icon(Icons.share_rounded),
              tooltip: 'Compartir',
              onPressed: _shareBundle,
            ),
          ],
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Color(0xFF6366F1)),
            SizedBox(height: 16),
            Text(
              'Generando Bundle FHIR R4...',
              style: TextStyle(
                color: Colors.white70,
                fontFamily: 'Inter',
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 48),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontFamily: 'Inter',
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _buildExport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                ),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Header info card.
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.health_and_safety_rounded,
                    color: Color(0xFF818CF8),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FHIR R4 Document Bundle',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Estandar HL7 FHIR R4 con LOINC codes',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontFamily: 'Inter',
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'R4',
                    style: TextStyle(
                      color: Color(0xFF22C55E),
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // JSON preview.
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF21262D)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SelectableText(
                  _prettyJson,
                  style: const TextStyle(
                    color: Color(0xFFE6EDF3),
                    fontFamily: 'monospace',
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ),
            ),
          ),
        ),

        // Bottom action bar.
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _copyToClipboard,
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Copiar JSON'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF818CF8),
                    side: const BorderSide(color: Color(0xFF4338CA)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _shareBundle,
                  icon: const Icon(Icons.share_rounded),
                  label: const Text(
                    'Compartir',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Stub patient for development — replace with real entity from repository.
// ---------------------------------------------------------------------------

class _StubPatient implements FhirExportablePatient {
  @override
  final String id;

  const _StubPatient({required this.id});

  @override
  String get fullName => 'Paciente Demo';
  @override
  String get email => 'demo@bariatric-platform.local';
  @override
  String? get phone => null;
  @override
  DateTime? get dateOfBirth => DateTime(1985, 6, 15);
  @override
  double? get bmi => 38.5;
  @override
  double? get weightKg => 110.0;
  @override
  double? get heightCm => 169.0;
  @override
  String get candidacyStatus => 'approved';
  @override
  String get lifecycleStage => 'postOp';
}
