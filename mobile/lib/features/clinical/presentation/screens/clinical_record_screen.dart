import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../injection/injection.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../../shared/widgets/shimmer_card.dart';
import '../../data/clinical_record_repository_impl.dart';
import '../../domain/clinical_record_entity.dart';

/// Clinical records screen with 4 tabs: Historia | Evolución | Exámenes | Timeline.
class ClinicalRecordScreen extends StatelessWidget {
  final String patientId;

  const ClinicalRecordScreen({super.key, required this.patientId});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          title: const Text('Historia Clínica'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Historia'),
              Tab(text: 'Evolucion'),
              Tab(text: 'Examenes'),
              Tab(text: 'Linea de Tiempo'),
            ],
          ),
        ),
        body: WithOfflineBanner(
          child: TabBarView(
            children: [
              _HistoryTab(patientId: patientId),
              _EvolutionTab(patientId: patientId),
              _ExamsTab(patientId: patientId),
              _TimelineTab(patientId: patientId),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _showAddRecordDialog(context),
          backgroundColor: AppTheme.primary,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
    );
  }

  void _showAddRecordDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddClinicalRecordSheet(patientId: patientId),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab: Historia (consultations + notes)
// ---------------------------------------------------------------------------

class _HistoryTab extends StatelessWidget {
  final String patientId;

  const _HistoryTab({required this.patientId});

  // Simulated records — replace with BLoC stream
  static final _records = [
    ClinicalRecordEntity(
      id: '1',
      patientId: 'p1',
      recordType: ClinicalRecordType.consultation,
      content:
          'Paciente candidato a cirugía bariátrica. IMC 38.5. '
          'Se inicia protocolo de evaluación multidisciplinaria. '
          'Psicología, nutrición y cardiología pendientes.',
      summary: 'Primera consulta — evaluación inicial',
      recordDate: DateTime(2026, 1, 15),
      createdAt: DateTime(2026, 1, 15),
      updatedAt: DateTime(2026, 1, 15),
    ),
    ClinicalRecordEntity(
      id: '2',
      patientId: 'p1',
      recordType: ClinicalRecordType.note,
      content:
          'Evaluación psicológica completada. No se encontraron '
          'contraindicaciones. Paciente motivado y con red de apoyo.',
      summary: 'Evaluación psicológica OK',
      recordDate: DateTime(2026, 1, 28),
      createdAt: DateTime(2026, 1, 28),
      updatedAt: DateTime(2026, 1, 28),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      itemCount: _records.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: AppTheme.spaceSM),
      itemBuilder: (_, i) => _RecordCard(record: _records[i]),
    );
  }
}

class _RecordCard extends StatelessWidget {
  final ClinicalRecordEntity record;

  const _RecordCard({required this.record});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _RecordTypeBadge(type: record.recordType),
                const Spacer(),
                Text(
                  '${record.recordDate.day}/${record.recordDate.month}/${record.recordDate.year}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (record.summary != null) ...[
              const SizedBox(height: AppTheme.spaceSM),
              Text(
                record.summary!,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
            const SizedBox(height: AppTheme.spaceXS),
            Text(
              record.content,
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            if (record.content.length > 200) ...[
              const SizedBox(height: AppTheme.spaceXS),
              TextButton(
                onPressed: () =>
                    _showFullRecord(context, record),
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                ),
                child: const Text('Ver completo'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showFullRecord(
      BuildContext context, ClinicalRecordEntity record) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(record.summary ?? record.recordTypeLabel),
        content: SingleChildScrollView(
          child: Text(record.content),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class _RecordTypeBadge extends StatelessWidget {
  final ClinicalRecordType type;

  const _RecordTypeBadge({required this.type});

  Color get _color {
    switch (type) {
      case ClinicalRecordType.consultation:
        return AppTheme.primary;
      case ClinicalRecordType.labResult:
        return AppTheme.secondary;
      case ClinicalRecordType.imaging:
        return const Color(0xFF7B1FA2);
      case ClinicalRecordType.surgical:
        return AppTheme.riskHigh;
      case ClinicalRecordType.note:
        return AppTheme.riskMedium;
      case ClinicalRecordType.vitals:
        return AppTheme.riskLow;
    }
  }

  String get _label {
    switch (type) {
      case ClinicalRecordType.consultation:
        return 'Consulta';
      case ClinicalRecordType.labResult:
        return 'Lab';
      case ClinicalRecordType.imaging:
        return 'Imagen';
      case ClinicalRecordType.surgical:
        return 'Qx';
      case ClinicalRecordType.note:
        return 'Nota';
      case ClinicalRecordType.vitals:
        return 'Signos V.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceSM,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: _color.withAlpha(25),
        borderRadius: AppTheme.borderRadiusSM,
        border: Border.all(color: _color.withAlpha(80)),
      ),
      child: Text(
        _label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _color,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab: Evolución (vitals over time)
// ---------------------------------------------------------------------------

class _EvolutionTab extends StatelessWidget {
  final String patientId;

  const _EvolutionTab({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ultimos Signos Vitales',
                    style:
                        Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppTheme.spaceMD),
                _VitalRow(
                    icon: Icons.favorite,
                    label: 'Presion arterial',
                    value: '125/82 mmHg',
                    normal: true),
                _VitalRow(
                    icon: Icons.monitor_heart_outlined,
                    label: 'Frecuencia cardiaca',
                    value: '78 bpm',
                    normal: true),
                _VitalRow(
                    icon: Icons.monitor_weight_outlined,
                    label: 'Peso',
                    value: '95.0 kg',
                    normal: true),
                _VitalRow(
                    icon: Icons.calculate_outlined,
                    label: 'IMC',
                    value: '33.7 kg/m²',
                    normal: false),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VitalRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool normal;

  const _VitalRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.normal,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          vertical: AppTheme.spaceXS),
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: normal ? AppTheme.riskLow : AppTheme.riskMedium),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
              child: Text(label,
                  style: Theme.of(context).textTheme.bodyMedium)),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color:
                  normal ? AppTheme.textPrimary : AppTheme.riskMedium,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab: Exámenes
// ---------------------------------------------------------------------------

class _ExamsTab extends StatefulWidget {
  final String patientId;

  const _ExamsTab({required this.patientId});

  @override
  State<_ExamsTab> createState() => _ExamsTabState();
}

class _ExamsTabState extends State<_ExamsTab> {
  late Future<Either<Failure, List<ClinicalRecordEntity>>> _future;

  @override
  void initState() {
    super.initState();
    _future = sl<ClinicalRecordRepositoryImpl>()
        .getRecordsForPatient(widget.patientId);
  }

  void _reload() {
    setState(() {
      _future = sl<ClinicalRecordRepositoryImpl>()
          .getRecordsForPatient(widget.patientId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Either<Failure, List<ClinicalRecordEntity>>>(
      future: _future,
      builder: (context, snapshot) {
        // Loading
        if (!snapshot.hasData) {
          return ListView(
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            children: const [ShimmerList(itemCount: 3, itemHeight: 88)],
          );
        }

        return snapshot.data!.fold(
          // Error
          (failure) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spaceLG),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline,
                      size: 48, color: AppTheme.riskMedium),
                  const SizedBox(height: AppTheme.spaceMD),
                  Text(
                    failure.message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppTheme.spaceMD),
                  OutlinedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
          // Success
          (records) {
            final exams = records
                .where((r) =>
                    r.recordType == ClinicalRecordType.labResult ||
                    r.recordType == ClinicalRecordType.imaging)
                .toList();

            if (exams.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.spaceLG),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.science_outlined,
                          size: 64, color: AppTheme.textSecondary),
                      const SizedBox(height: AppTheme.spaceMD),
                      Text(
                        'Sin exámenes registrados',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppTheme.spaceXS),
                      Text(
                        'Los laboratorios e imagenología\naparecerán aquí cuando se agreguen.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppTheme.spaceMD),
                itemCount: exams.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppTheme.spaceSM),
                itemBuilder: (_, i) => _ExamCard(record: exams[i]),
              ),
            );
          },
        );
      },
    );
  }
}

/// Tarjeta específica para exámenes (laboratorio e imagenología)
/// con íconos diferenciados y soporte para mostrar adjuntos.
class _ExamCard extends StatelessWidget {
  final ClinicalRecordEntity record;

  const _ExamCard({required this.record});

  IconData get _icon {
    switch (record.recordType) {
      case ClinicalRecordType.labResult:
        return Icons.biotech_outlined;
      case ClinicalRecordType.imaging:
        return Icons.image_search_outlined;
      default:
        return Icons.article_outlined;
    }
  }

  Color get _iconColor {
    switch (record.recordType) {
      case ClinicalRecordType.labResult:
        return AppTheme.secondary;
      case ClinicalRecordType.imaging:
        return const Color(0xFF7B1FA2);
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ícono tipo examen
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _iconColor.withAlpha(25),
                borderRadius: AppTheme.borderRadiusMD,
              ),
              child: Icon(_icon, color: _iconColor, size: 22),
            ),
            const SizedBox(width: AppTheme.spaceMD),
            // Contenido
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _RecordTypeBadge(type: record.recordType),
                      const Spacer(),
                      Text(
                        '${record.recordDate.day}/${record.recordDate.month}/${record.recordDate.year}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  if (record.summary != null) ...[
                    const SizedBox(height: AppTheme.spaceXS),
                    Text(
                      record.summary!,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                  const SizedBox(height: AppTheme.spaceXS),
                  Text(
                    record.content,
                    style: Theme.of(context).textTheme.bodyMedium,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (record.attachments.isNotEmpty) ...[
                    const SizedBox(height: AppTheme.spaceXS),
                    Row(
                      children: [
                        Icon(Icons.attach_file,
                            size: 14, color: AppTheme.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          '${record.attachments.length} adjunto(s)',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.textSecondary,
                                  ),
                        ),
                      ],
                    ),
                  ],
                  if (record.content.length > 150) ...[
                    const SizedBox(height: AppTheme.spaceXS),
                    TextButton(
                      onPressed: () => _showFullRecord(context),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: EdgeInsets.zero,
                      ),
                      child: const Text('Ver completo'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFullRecord(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(record.summary ?? record.recordTypeLabel),
        content: SingleChildScrollView(child: Text(record.content)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tab: Línea de Tiempo
// ---------------------------------------------------------------------------

class _TimelineTab extends StatelessWidget {
  final String patientId;

  const _TimelineTab({required this.patientId});

  static final _events = [
    _TimelineEvent(
      date: DateTime(2026, 1, 15),
      title: 'Primera consulta',
      description: 'Evaluación inicial — candidato aprobado',
      type: ClinicalRecordType.consultation,
    ),
    _TimelineEvent(
      date: DateTime(2026, 1, 28),
      title: 'Evaluación psicológica',
      description: 'Sin contraindicaciones',
      type: ClinicalRecordType.note,
    ),
    _TimelineEvent(
      date: DateTime(2026, 2, 10),
      title: 'Laboratorios pre-qx',
      description: 'Perfil lipídico, glucosa, hemograma',
      type: ClinicalRecordType.labResult,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      itemCount: _events.length,
      itemBuilder: (_, i) {
        final event = _events[i];
        final isLast = i == _events.length - 1;
        return _TimelineTile(event: event, isLast: isLast);
      },
    );
  }
}

class _TimelineEvent {
  final DateTime date;
  final String title;
  final String description;
  final ClinicalRecordType type;

  const _TimelineEvent({
    required this.date,
    required this.title,
    required this.description,
    required this.type,
  });
}

class _TimelineTile extends StatelessWidget {
  final _TimelineEvent event;
  final bool isLast;

  const _TimelineTile({required this.event, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline column
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppTheme.primaryLight, width: 2),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppTheme.primaryContainer,
                    ),
                  ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(
                  bottom: AppTheme.spaceMD),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding:
                      const EdgeInsets.all(AppTheme.spaceMD),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${event.date.day}/${event.date.month}/${event.date.year}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        event.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall,
                      ),
                      const SizedBox(height: AppTheme.spaceXS),
                      Text(
                        event.description,
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add record bottom sheet
// ---------------------------------------------------------------------------

/// Public bottom sheet for adding a clinical record.
///
/// Can be invoked from any screen via [showModalBottomSheet].
/// [initialType] pre-selects the record type (defaults to [ClinicalRecordType.consultation]).
class AddClinicalRecordSheet extends StatefulWidget {
  final String patientId;
  final ClinicalRecordType initialType;

  const AddClinicalRecordSheet({
    super.key,
    required this.patientId,
    this.initialType = ClinicalRecordType.consultation,
  });

  @override
  State<AddClinicalRecordSheet> createState() => _AddClinicalRecordSheetState();
}

class _AddClinicalRecordSheetState extends State<AddClinicalRecordSheet> {
  late ClinicalRecordType _selectedType;
  final _contentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
  }

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLG)),
      ),
      padding: EdgeInsets.only(
        left: AppTheme.spaceMD,
        right: AppTheme.spaceMD,
        top: AppTheme.spaceMD,
        bottom:
            MediaQuery.of(context).viewInsets.bottom +
                AppTheme.spaceMD,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: AppTheme.borderRadiusSM,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          Text('Nuevo Registro',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTheme.spaceMD),
          DropdownButtonFormField<ClinicalRecordType>(
            value: _selectedType,
            decoration: const InputDecoration(
              labelText: 'Tipo de registro',
            ),
            items: ClinicalRecordType.values
                .map((t) => DropdownMenuItem(
                      value: t,
                      child: Text(ClinicalRecordEntity(
                        id: '',
                        patientId: '',
                        recordType: t,
                        content: '',
                        recordDate: DateTime.now(),
                        createdAt: DateTime.now(),
                        updatedAt: DateTime.now(),
                      ).recordTypeLabel),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedType = v);
            },
          ),
          const SizedBox(height: AppTheme.spaceMD),
          TextField(
            controller: _contentController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Contenido',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Guardar Registro'),
            ),
          ),
        ],
      ),
    );
  }
}
