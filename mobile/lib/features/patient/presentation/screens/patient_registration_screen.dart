import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_router.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../cubit/patient_registration_cubit.dart';

/// 4-step patient registration screen with stepper header.
///
/// Steps:
///   1 – Personal data (name, phone, DOB)
///   2 – Clinical data (weight, height, comorbidities + BMI auto-calc)
///   3 – Medical history (allergies, previous surgeries)
///   4 – Consent (informed consent + privacy policy)
///
/// [onComplete] — optional callback invoked when registration succeeds.
/// If null, navigates to [AppRoutes.patientDashboard] (self-registration flow).
/// If provided (e.g. doctor registering a patient), the caller controls navigation.
class PatientRegistrationScreen extends StatelessWidget {
  final VoidCallback? onComplete;

  const PatientRegistrationScreen({super.key, this.onComplete});

  @override
  Widget build(BuildContext context) {
    return BlocListener<PatientRegistrationCubit, PatientRegistrationState>(
      listener: (context, state) {
        if (state.isComplete) {
          final handler = onComplete;
          if (handler != null) {
            handler();
          } else {
            context.go(AppRoutes.patientDashboard);
          }
        }
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppTheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          title: const Text('Registro de Paciente'),
          leading: BlocBuilder<PatientRegistrationCubit,
              PatientRegistrationState>(
            builder: (context, state) {
              if (state.currentStep == RegistrationStep.personalData) {
                // On first step show logout so the user can switch accounts
                return IconButton(
                  icon: const Icon(Icons.logout),
                  tooltip: 'Cerrar sesión',
                  onPressed: () {
                    context.read<AuthBloc>().add(const LogoutRequested());
                    context.go(AppRoutes.login);
                  },
                );
              }
              return IconButton(
                icon: const Icon(Icons.arrow_back_ios_new),
                onPressed: () =>
                    context.read<PatientRegistrationCubit>().goBack(),
              );
            },
          ),
        ),
        body: Column(
          children: [
            _StepperHeader(),
            Expanded(
              child: BlocBuilder<PatientRegistrationCubit,
                  PatientRegistrationState>(
                builder: (context, state) {
                  switch (state.currentStep) {
                    case RegistrationStep.personalData:
                      return const _Step1PersonalData();
                    case RegistrationStep.clinicalData:
                      return const _Step2ClinicalData();
                    case RegistrationStep.medicalHistory:
                      return const _Step3MedicalHistory();
                    case RegistrationStep.consent:
                      return const _Step4Consent();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Stepper header (4 steps)
// ---------------------------------------------------------------------------

class _StepperHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
      buildWhen: (p, c) => p.currentStep != c.currentStep,
      builder: (context, state) {
        final stepIndex = state.currentStep.index;
        return Container(
          color: AppTheme.surface,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceLG,
            vertical: AppTheme.spaceMD,
          ),
          child: Row(
            children: [
              _StepDot(index: 0, currentIndex: stepIndex, label: 'Personal'),
              _StepConnector(active: stepIndex >= 1),
              _StepDot(index: 1, currentIndex: stepIndex, label: 'Clínico'),
              _StepConnector(active: stepIndex >= 2),
              _StepDot(index: 2, currentIndex: stepIndex, label: 'Historial'),
              _StepConnector(active: stepIndex >= 3),
              _StepDot(index: 3, currentIndex: stepIndex, label: 'Consentimiento'),
            ],
          ),
        );
      },
    );
  }
}

class _StepDot extends StatelessWidget {
  final int index;
  final int currentIndex;
  final String label;

  const _StepDot({
    required this.index,
    required this.currentIndex,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = index < currentIndex;
    final isActive = index == currentIndex;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isDone
                ? AppTheme.primary
                : isActive
                    ? AppTheme.primary
                    : AppTheme.surfaceVariant,
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? AppTheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Center(
            child: isDone
                ? const Icon(Icons.check, color: Colors.white, size: 16)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isActive
                          ? Colors.white
                          : AppTheme.textSecondary,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 10,
            fontWeight:
                isActive ? FontWeight.w600 : FontWeight.w400,
            color:
                isActive ? AppTheme.primary : AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _StepConnector extends StatelessWidget {
  final bool active;

  const _StepConnector({required this.active});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 2,
        margin: const EdgeInsets.only(bottom: 20),
        color: active ? AppTheme.primary : AppTheme.surfaceVariant,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 1: Personal data
// ---------------------------------------------------------------------------

class _Step1PersonalData extends StatefulWidget {
  const _Step1PersonalData();

  @override
  State<_Step1PersonalData> createState() => _Step1PersonalDataState();
}

class _Step1PersonalDataState extends State<_Step1PersonalData> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Pre-fill phone with Chilean country+carrier prefix.
    _phoneController.text = '+569';
    // Load doctors and sync initial phone value after the first frame
    // so the cubit is available via context.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PatientRegistrationCubit>()
          ..loadDoctors()
          ..updatePhone('+569');
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Datos Personales',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppTheme.spaceSM),
          Text(
            'Esta información es confidencial y está protegida.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
          ),
          const SizedBox(height: AppTheme.spaceLG),
          AppTextField(
            label: 'Nombre completo',
            hint: 'Como aparece en tu identificación',
            controller: _nameController,
            prefixIcon: Icons.person_outline,
            onChanged: (v) =>
                context.read<PatientRegistrationCubit>().updateName(v),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          AppTextField(
            label: 'Teléfono celular (opcional)',
            hint: '+56 9 1234 5678',
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              // Only +, digits and spaces; cap at 12 meaningful chars (+569XXXXXXXX)
              FilteringTextInputFormatter.allow(RegExp(r'[+\d]')),
              LengthLimitingTextInputFormatter(12),
            ],
            prefixIcon: Icons.phone_outlined,
            onChanged: (v) =>
                context.read<PatientRegistrationCubit>().updatePhone(v),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          _DateOfBirthPicker(),
          const SizedBox(height: AppTheme.spaceMD),
          _DoctorDropdown(),
          const SizedBox(height: AppTheme.spaceXL),
          AppButton(
            label: 'Continuar',
            onPressed: () =>
                context.read<PatientRegistrationCubit>().nextFromPersonalData(),
            trailingIcon: Icons.arrow_forward,
          ),
        ],
      ),
    );
  }
}

class _DateOfBirthPicker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
      buildWhen: (p, c) => p.dateOfBirth != c.dateOfBirth,
      builder: (context, state) {
        return InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: state.dateOfBirth ??
                  DateTime.now().subtract(const Duration(days: 365 * 30)),
              firstDate: DateTime(1920),
              lastDate: DateTime.now().subtract(
                  const Duration(days: 365 * 16)),
              helpText: 'Selecciona tu fecha de nacimiento',
            );
            if (picked != null && context.mounted) {
              context
                  .read<PatientRegistrationCubit>()
                  .updateDateOfBirth(picked);
            }
          },
          borderRadius: AppTheme.borderRadiusMD,
          child: Container(
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant,
              borderRadius: AppTheme.borderRadiusMD,
            ),
            child: Row(
              children: [
                const Icon(Icons.cake_outlined,
                    color: AppTheme.textSecondary),
                const SizedBox(width: AppTheme.spaceSM),
                Expanded(
                  child: Text(
                    state.dateOfBirth != null
                        ? '${state.dateOfBirth!.day}/${state.dateOfBirth!.month}/${state.dateOfBirth!.year}'
                        : 'Fecha de nacimiento (opcional)',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      color: state.dateOfBirth != null
                          ? AppTheme.textPrimary
                          : AppTheme.textDisabled,
                    ),
                  ),
                ),
                const Icon(Icons.calendar_today_outlined,
                    color: AppTheme.textSecondary, size: 18),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Doctor selection card (Step 1)
// ---------------------------------------------------------------------------

/// Prominent, always-visible doctor selection.
///
/// Three states:
///   • Loading  — spinner while fetching from /doctors
///   • Empty    — offline message + retry button
///   • Populated — required dropdown (cannot advance without selecting)
class _DoctorDropdown extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
      buildWhen: (p, c) =>
          p.availableDoctors != c.availableDoctors ||
          p.selectedDoctorId != c.selectedDoctorId ||
          p.isDoctorsLoading != c.isDoctorsLoading,
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Section header ─────────────────────────────────────────────
            Row(
              children: [
                const Icon(
                  Icons.medical_services_outlined,
                  color: AppTheme.primary,
                  size: 18,
                ),
                const SizedBox(width: AppTheme.spaceSM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: const TextSpan(
                          children: [
                            TextSpan(
                              text: 'Médico de cabecera',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            TextSpan(
                              text: ' *',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.riskHigh,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'Médico que hará seguimiento a tu tratamiento.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceSM),

            // ── State: loading ─────────────────────────────────────────────
            if (state.isDoctorsLoading)
              _DoctorLoadingField()

            // ── State: no doctors (offline / none registered) ──────────────
            else if (state.availableDoctors.isEmpty)
              _DoctorOfflineField(
                onRetry: () =>
                    context.read<PatientRegistrationCubit>().loadDoctors(),
              )

            // ── State: populated — required selection ──────────────────────
            else
              DropdownButtonFormField<String?>(
                // BlocBuilder fully rebuilds on state change so initialValue
                // always reflects the current selection.
                initialValue: state.selectedDoctorId,
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.person_search_outlined,
                    color: AppTheme.primary,
                  ),
                  filled: true,
                  fillColor: AppTheme.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius: AppTheme.borderRadiusMD,
                    borderSide: BorderSide.none,
                  ),
                  // Red border when nothing selected; neutral when selected.
                  enabledBorder: state.selectedDoctorId == null
                      ? OutlineInputBorder(
                          borderRadius: AppTheme.borderRadiusMD,
                          borderSide: BorderSide(
                            color: AppTheme.riskHigh.withAlpha(120),
                            width: 1.5,
                          ),
                        )
                      : OutlineInputBorder(
                          borderRadius: AppTheme.borderRadiusMD,
                          borderSide: BorderSide.none,
                        ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppTheme.borderRadiusMD,
                    borderSide:
                        const BorderSide(color: AppTheme.primary, width: 2),
                  ),
                ),
                hint: const Text(
                  'Selecciona tu médico de cabecera',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: AppTheme.textDisabled,
                  ),
                ),
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  color: AppTheme.textPrimary,
                ),
                isExpanded: true,
                onChanged: (id) =>
                    context.read<PatientRegistrationCubit>().setDoctor(id),
                items: state.availableDoctors
                    .map(
                      (d) => DropdownMenuItem<String?>(
                        value: d.id,
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: AppTheme.primaryContainer,
                              child: Text(
                                d.displayName.isNotEmpty
                                    ? d.displayName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppTheme.spaceSM),
                            Expanded(
                              child: Text(
                                d.displayName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        );
      },
    );
  }
}

/// Shown while fetching doctors from the API.
class _DoctorLoadingField extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: AppTheme.borderRadiusMD,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMD),
      child: const Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.primary,
            ),
          ),
          SizedBox(width: AppTheme.spaceSM),
          Text(
            'Cargando médicos disponibles…',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the doctor list couldn't be loaded (offline or no doctors).
class _DoctorOfflineField extends StatelessWidget {
  final VoidCallback onRetry;
  const _DoctorOfflineField({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: AppTheme.borderRadiusMD,
        border: Border.all(
          color: AppTheme.riskMedium.withAlpha(100),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMD,
        vertical: AppTheme.spaceSM,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_outlined,
            color: AppTheme.riskMedium,
            size: 20,
          ),
          const SizedBox(width: AppTheme.spaceSM),
          const Expanded(
            child: Text(
              'Sin conexión — podrás asignar tu médico más adelante.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Reintentar',
              style: TextStyle(fontFamily: 'Inter', fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 2: Clinical data
// ---------------------------------------------------------------------------

class _Step2ClinicalData extends StatefulWidget {
  const _Step2ClinicalData();

  @override
  State<_Step2ClinicalData> createState() => _Step2ClinicalDataState();
}

class _Step2ClinicalDataState extends State<_Step2ClinicalData> {
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();

  static const _comorbidities = [
    'Diabetes tipo 2',
    'Hipertensión arterial',
    'Apnea del sueño',
    'Dislipidemia',
    'Reflujo gastroesofágico',
    'Artrosis',
    'Hígado graso',
    'Síndrome metabólico',
  ];

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Datos Clínicos',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppTheme.spaceSM),
          Text(
            'Esta información ayuda a evaluar tu elegibilidad para el programa.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
          ),
          const SizedBox(height: AppTheme.spaceLG),
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Peso (kg)',
                  hint: 'Ej: 95.5',
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d{0,3}\.?\d{0,1}'))
                  ],
                  prefixIcon: Icons.monitor_weight_outlined,
                  onChanged: (v) {
                    final parsed = double.tryParse(v);
                    context
                        .read<PatientRegistrationCubit>()
                        .updateWeight(parsed);
                  },
                ),
              ),
              const SizedBox(width: AppTheme.spaceMD),
              Expanded(
                child: AppTextField(
                  label: 'Estatura (cm)',
                  hint: 'Ej: 168',
                  controller: _heightController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d{0,3}'))
                  ],
                  prefixIcon: Icons.height,
                  onChanged: (v) {
                    final parsed = double.tryParse(v);
                    context
                        .read<PatientRegistrationCubit>()
                        .updateHeight(parsed);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceSM),
          _BmiDisplay(),
          const SizedBox(height: AppTheme.spaceLG),
          Text('Comorbilidades',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: AppTheme.spaceSM),
          Text(
            'Selecciona las condiciones que apliquen.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppTheme.spaceSM),
          BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
            buildWhen: (p, c) => p.comorbidities != c.comorbidities,
            builder: (context, state) {
              return Wrap(
                spacing: AppTheme.spaceSM,
                runSpacing: AppTheme.spaceXS,
                children: _comorbidities
                    .map((c) => _SelectableChip(
                          label: c,
                          selected: state.comorbidities.contains(c),
                          onTap: () => context
                              .read<PatientRegistrationCubit>()
                              .toggleComorbidity(c),
                        ))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: AppTheme.spaceXL),
          AppButton(
            label: 'Continuar',
            onPressed: () =>
                context.read<PatientRegistrationCubit>().nextFromClinicalData(),
            trailingIcon: Icons.arrow_forward,
          ),
        ],
      ),
    );
  }
}

class _BmiDisplay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
      buildWhen: (p, c) =>
          p.weightKg != c.weightKg || p.heightCm != c.heightCm,
      builder: (context, state) {
        if (state.bmi == null) return const SizedBox.shrink();
        final bmi = state.bmi!;
        final color = bmi < 30
            ? AppTheme.riskLow
            : bmi < 40
                ? AppTheme.riskMedium
                : AppTheme.riskHigh;
        final label = bmi < 30
            ? 'Sobrepeso'
            : bmi < 35
                ? 'Obesidad grado I'
                : bmi < 40
                    ? 'Obesidad grado II'
                    : 'Obesidad grado III (mórbida)';

        return Container(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          decoration: BoxDecoration(
            color: color.withAlpha(20),
            borderRadius: AppTheme.borderRadiusMD,
            border: Border.all(color: color.withAlpha(80)),
          ),
          child: Row(
            children: [
              Icon(Icons.calculate_outlined, color: color, size: 20),
              const SizedBox(width: AppTheme.spaceSM),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'IMC: ${bmi.toStringAsFixed(1)} kg/m²',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: color,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Step 3: Medical history (allergies + previous surgeries)
// ---------------------------------------------------------------------------

class _Step3MedicalHistory extends StatefulWidget {
  const _Step3MedicalHistory();

  @override
  State<_Step3MedicalHistory> createState() => _Step3MedicalHistoryState();
}

class _Step3MedicalHistoryState extends State<_Step3MedicalHistory> {
  final _allergyController = TextEditingController();
  final _surgeryController = TextEditingController();
  final _treatmentController = TextEditingController();

  // Common allergy suggestions
  static const _commonAllergies = [
    'Penicilina',
    'Ibuprofeno / AINEs',
    'Aspirina',
    'Látex',
    'Frutos secos',
    'Mariscos',
    'Contraste yodado',
    'Sulfonamidas',
    'Codeína',
    'Polen',
  ];

  // Previous weight-loss treatments (IFSO 2022 conservative management history)
  static const _commonTreatments = [
    'Dieta hipocalórica supervisada',
    'Dieta cetogénica',
    'Plan nutricional con nutricionista',
    'Orlistat (Xenical)',
    'Metformina para control de peso',
    'Balón intragástrico',
    'Liraglutida / Semaglutida',
    'Programa de actividad física estructurado',
    'Psicoterapia / apoyo psicológico',
    'Otro tratamiento médico supervisado',
  ];

  // Common previous surgeries
  static const _commonSurgeries = [
    'Apendicectomía',
    'Colecistectomía',
    'Cesárea',
    'Hernioplastía',
    'Histerectomía',
    'Tiroidectomía',
    'Funduplicatura (Nissen)',
    'Banda gástrica',
    'Manga gástrica',
  ];

  @override
  void dispose() {
    _allergyController.dispose();
    _surgeryController.dispose();
    _treatmentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Historial Médico',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppTheme.spaceSM),
          Text(
            'Esta información es opcional pero ayuda a planificar mejor tu tratamiento.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
          ),
          const SizedBox(height: AppTheme.spaceLG),

          // ── Allergies ────────────────────────────────────────────────────
          _SectionHeader(
            icon: Icons.warning_amber_outlined,
            iconColor: AppTheme.riskMedium,
            title: 'Alergias',
            subtitle: 'Selecciona o agrega las alergias conocidas.',
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Suggestion chips
          BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
            buildWhen: (p, c) => p.allergies != c.allergies,
            builder: (context, state) {
              return Wrap(
                spacing: AppTheme.spaceSM,
                runSpacing: AppTheme.spaceXS,
                children: _commonAllergies
                    .map((a) => _SelectableChip(
                          label: a,
                          selected: state.allergies.contains(a),
                          onTap: () {
                            final cubit =
                                context.read<PatientRegistrationCubit>();
                            state.allergies.contains(a)
                                ? cubit.removeAllergy(a)
                                : cubit.addAllergy(a);
                          },
                        ))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Custom allergy input
          _TagInput(
            controller: _allergyController,
            hint: 'Agregar alergia personalizada…',
            icon: Icons.add_circle_outline,
            onAdd: (value) {
              context.read<PatientRegistrationCubit>().addAllergy(value);
              _allergyController.clear();
            },
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Selected allergies (removable)
          BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
            buildWhen: (p, c) => p.allergies != c.allergies,
            builder: (context, state) {
              final custom = state.allergies
                  .where((a) => !_commonAllergies.contains(a))
                  .toList();
              if (custom.isEmpty) return const SizedBox.shrink();
              return _RemovableTagList(
                tags: custom,
                color: AppTheme.riskMedium,
                onRemove: (a) =>
                    context.read<PatientRegistrationCubit>().removeAllergy(a),
              );
            },
          ),

          const SizedBox(height: AppTheme.spaceLG),

          // ── Previous surgeries ───────────────────────────────────────────
          _SectionHeader(
            icon: Icons.medical_services_outlined,
            iconColor: AppTheme.primary,
            title: 'Operaciones anteriores',
            subtitle:
                'Selecciona o agrega cirugías o procedimientos previos.',
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Suggestion chips
          BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
            buildWhen: (p, c) => p.previousSurgeries != c.previousSurgeries,
            builder: (context, state) {
              return Wrap(
                spacing: AppTheme.spaceSM,
                runSpacing: AppTheme.spaceXS,
                children: _commonSurgeries
                    .map((s) => _SelectableChip(
                          label: s,
                          selected: state.previousSurgeries.contains(s),
                          onTap: () {
                            final cubit =
                                context.read<PatientRegistrationCubit>();
                            state.previousSurgeries.contains(s)
                                ? cubit.removePreviousSurgery(s)
                                : cubit.addPreviousSurgery(s);
                          },
                        ))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Custom surgery input
          _TagInput(
            controller: _surgeryController,
            hint: 'Agregar otra cirugía o procedimiento…',
            icon: Icons.add_circle_outline,
            onAdd: (value) {
              context
                  .read<PatientRegistrationCubit>()
                  .addPreviousSurgery(value);
              _surgeryController.clear();
            },
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Custom surgeries (removable)
          BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
            buildWhen: (p, c) => p.previousSurgeries != c.previousSurgeries,
            builder: (context, state) {
              final custom = state.previousSurgeries
                  .where((s) => !_commonSurgeries.contains(s))
                  .toList();
              if (custom.isEmpty) return const SizedBox.shrink();
              return _RemovableTagList(
                tags: custom,
                color: AppTheme.primary,
                onRemove: (s) => context
                    .read<PatientRegistrationCubit>()
                    .removePreviousSurgery(s),
              );
            },
          ),

          const SizedBox(height: AppTheme.spaceLG),

          // ── Previous weight-loss treatments ──────────────────────────────
          _SectionHeader(
            icon: Icons.monitor_heart_outlined,
            iconColor: AppTheme.secondary,
            title: 'Tratamientos previos de pérdida de peso',
            subtitle:
                'Según IFSO 2022, el historial de tratamientos conservadores '
                'apoya la candidatura quirúrgica. Selecciona los que hayas realizado.',
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Suggestion chips
          BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
            buildWhen: (p, c) =>
                p.previousTreatments != c.previousTreatments,
            builder: (context, state) {
              return Wrap(
                spacing: AppTheme.spaceSM,
                runSpacing: AppTheme.spaceXS,
                children: _commonTreatments
                    .map((t) => _SelectableChip(
                          label: t,
                          selected:
                              state.previousTreatments.contains(t),
                          onTap: () => context
                              .read<PatientRegistrationCubit>()
                              .togglePreviousTreatment(t),
                        ))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Custom treatment input
          _TagInput(
            controller: _treatmentController,
            hint: 'Agregar otro tratamiento…',
            icon: Icons.add_circle_outline,
            onAdd: (value) {
              context
                  .read<PatientRegistrationCubit>()
                  .addPreviousTreatment(value);
              _treatmentController.clear();
            },
          ),
          const SizedBox(height: AppTheme.spaceSM),

          // Custom treatments (removable)
          BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
            buildWhen: (p, c) =>
                p.previousTreatments != c.previousTreatments,
            builder: (context, state) {
              final custom = state.previousTreatments
                  .where((t) => !_commonTreatments.contains(t))
                  .toList();
              if (custom.isEmpty) return const SizedBox.shrink();
              return _RemovableTagList(
                tags: custom,
                color: AppTheme.secondary,
                onRemove: (t) => context
                    .read<PatientRegistrationCubit>()
                    .removePreviousTreatment(t),
              );
            },
          ),

          const SizedBox(height: AppTheme.spaceXL),
          AppButton(
            label: 'Continuar',
            onPressed: () => context
                .read<PatientRegistrationCubit>()
                .nextFromMedicalHistory(),
            trailingIcon: Icons.arrow_forward,
          ),
        ],
      ),
    );
  }
}

/// Labelled section header with icon + title + subtitle.
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 22),
        const SizedBox(width: AppTheme.spaceSM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      )),
            ],
          ),
        ),
      ],
    );
  }
}

/// Text field + "Agregar" button for free-text tag input.
class _TagInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final ValueChanged<String> onAdd;

  const _TagInput({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: AppTheme.textDisabled,
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              filled: true,
              fillColor: AppTheme.surfaceVariant,
              border: OutlineInputBorder(
                borderRadius: AppTheme.borderRadiusMD,
                borderSide: BorderSide.none,
              ),
            ),
            style: const TextStyle(fontFamily: 'Inter', fontSize: 14),
            textInputAction: TextInputAction.done,
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) onAdd(v);
            },
          ),
        ),
        const SizedBox(width: AppTheme.spaceSM),
        IconButton.filled(
          onPressed: () {
            final v = controller.text;
            if (v.trim().isNotEmpty) onAdd(v);
          },
          icon: Icon(icon),
          style: IconButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: AppTheme.borderRadiusMD,
            ),
          ),
        ),
      ],
    );
  }
}

/// Horizontally-scrollable list of removable tags (custom entries only).
class _RemovableTagList extends StatelessWidget {
  final List<String> tags;
  final Color color;
  final ValueChanged<String> onRemove;

  const _RemovableTagList({
    required this.tags,
    required this.color,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTheme.spaceXS,
      runSpacing: AppTheme.spaceXS,
      children: tags
          .map((t) => Chip(
                label: Text(t,
                    style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: color)),
                deleteIcon:
                    Icon(Icons.close, size: 14, color: color),
                onDeleted: () => onRemove(t),
                backgroundColor: color.withAlpha(20),
                side: BorderSide(color: color.withAlpha(80)),
                deleteIconColor: color,
              ))
          .toList(),
    );
  }
}

class _SelectableChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? AppTheme.primaryDark : AppTheme.textPrimary,
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      backgroundColor: AppTheme.surfaceVariant,
      selectedColor: AppTheme.primaryContainer,
      checkmarkColor: AppTheme.primaryDark,
      side: BorderSide(
        color: selected
            ? AppTheme.primaryDark.withAlpha(120)
            : AppTheme.primaryDark.withAlpha(40),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 4: Consent
// ---------------------------------------------------------------------------

class _Step4Consent extends StatelessWidget {
  const _Step4Consent();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spaceLG),
      child: BlocBuilder<PatientRegistrationCubit, PatientRegistrationState>(
        builder: (context, state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Consentimiento',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppTheme.spaceSM),
              Text(
                'Lee y acepta los siguientes documentos para completar tu registro.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
              ),
              const SizedBox(height: AppTheme.spaceLG),
              _ConsentCard(
                title: 'Consentimiento Informado',
                description:
                    'Autorizo el uso de mis datos de salud para el seguimiento de mi tratamiento bariátrico. '
                    'Entiendo que mis datos son confidenciales y solo accesibles por mi equipo médico.',
                icon: Icons.medical_information_outlined,
                value: state.consentAccepted,
                onChanged: (v) =>
                    context.read<PatientRegistrationCubit>().toggleConsent(v),
              ),
              const SizedBox(height: AppTheme.spaceMD),
              _ConsentCard(
                title: 'Política de Privacidad',
                description:
                    'Acepto la política de privacidad y el tratamiento de mis datos personales conforme '
                    'a la Ley Federal de Protección de Datos Personales.',
                icon: Icons.shield_outlined,
                value: state.privacyAccepted,
                onChanged: (v) =>
                    context.read<PatientRegistrationCubit>().togglePrivacy(v),
              ),
              const SizedBox(height: AppTheme.spaceXL),
              AppButton(
                label: 'Completar registro',
                onPressed: state.step4Valid
                    ? () =>
                        context.read<PatientRegistrationCubit>().submit()
                    : null,
                isLoading: state.isLoading,
                leadingIcon: Icons.check_circle_outline,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ConsentCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ConsentCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: AppTheme.borderRadiusMD,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppTheme.primary, size: 24),
              const SizedBox(width: AppTheme.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppTheme.spaceXS),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppTheme.spaceSM),
              Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                activeColor: AppTheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
