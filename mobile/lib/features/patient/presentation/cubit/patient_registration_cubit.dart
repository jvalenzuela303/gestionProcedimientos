import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/doctor_summary.dart';
import '../../domain/patient_entity.dart';
import '../../data/patient_repository_impl.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

enum RegistrationStep { personalData, clinicalData, medicalHistory, consent }

class PatientRegistrationState extends Equatable {
  final RegistrationStep currentStep;
  final bool isLoading;
  final String? errorMessage;
  final bool isComplete;

  // Step 1: Personal data
  final String name;
  final String phone;
  final DateTime? dateOfBirth;

  // Step 1: Doctor assignment (optional)
  final List<DoctorSummary> availableDoctors;
  final String? selectedDoctorId;
  final bool isDoctorsLoading;

  // Step 2: Clinical data
  final double? weightKg;
  final double? heightCm;
  final List<String> comorbidities;

  // Step 3: Medical history
  final List<String> allergies;
  final List<String> previousSurgeries;

  /// Previous weight-loss treatments (IFSO 2022 — conservative management history).
  /// Used by the AI candidacy evaluator and supports surgical candidacy for BMI 35-40.
  final List<String> previousTreatments;

  // Step 4: Consent
  final bool consentAccepted;
  final bool privacyAccepted;

  const PatientRegistrationState({
    this.currentStep = RegistrationStep.personalData,
    this.isLoading = false,
    this.errorMessage,
    this.isComplete = false,
    this.name = '',
    this.phone = '',
    this.dateOfBirth,
    this.availableDoctors = const [],
    this.selectedDoctorId,
    this.isDoctorsLoading = false,
    this.weightKg,
    this.heightCm,
    this.comorbidities = const [],
    this.allergies = const [],
    this.previousSurgeries = const [],
    this.previousTreatments = const [],
    this.consentAccepted = false,
    this.privacyAccepted = false,
  });

  double? get bmi {
    if (weightKg == null || heightCm == null || heightCm! <= 0) return null;
    final heightM = heightCm! / 100.0;
    return weightKg! / (heightM * heightM);
  }

  bool get step1Valid => name.trim().length >= 3;
  bool get step2Valid => weightKg != null && heightCm != null;
  // Step 3 (medical history) is always valid — all fields are optional
  bool get step3Valid => true;
  bool get step4Valid => consentAccepted && privacyAccepted;

  PatientRegistrationState copyWith({
    RegistrationStep? currentStep,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool? isComplete,
    String? name,
    String? phone,
    DateTime? dateOfBirth,
    List<DoctorSummary>? availableDoctors,
    // Use a sentinel so null can be set explicitly (clear selection).
    Object? selectedDoctorId = _keep,
    bool? isDoctorsLoading,
    double? weightKg,
    double? heightCm,
    List<String>? comorbidities,
    List<String>? allergies,
    List<String>? previousSurgeries,
    List<String>? previousTreatments,
    bool? consentAccepted,
    bool? privacyAccepted,
  }) {
    return PatientRegistrationState(
      currentStep: currentStep ?? this.currentStep,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isComplete: isComplete ?? this.isComplete,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      availableDoctors: availableDoctors ?? this.availableDoctors,
      selectedDoctorId: identical(selectedDoctorId, _keep)
          ? this.selectedDoctorId
          : selectedDoctorId as String?,
      isDoctorsLoading: isDoctorsLoading ?? this.isDoctorsLoading,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      comorbidities: comorbidities ?? this.comorbidities,
      allergies: allergies ?? this.allergies,
      previousSurgeries: previousSurgeries ?? this.previousSurgeries,
      previousTreatments: previousTreatments ?? this.previousTreatments,
      consentAccepted: consentAccepted ?? this.consentAccepted,
      privacyAccepted: privacyAccepted ?? this.privacyAccepted,
    );
  }

  @override
  List<Object?> get props => [
        currentStep, isLoading, errorMessage, isComplete,
        name, phone, dateOfBirth,
        availableDoctors, selectedDoctorId, isDoctorsLoading,
        weightKg, heightCm,
        comorbidities, allergies, previousSurgeries, previousTreatments,
        consentAccepted, privacyAccepted,
      ];
}

// Sentinel for copyWith to distinguish "not provided" from explicit null.
const _keep = Object();

// ---------------------------------------------------------------------------
// Cubit
// ---------------------------------------------------------------------------

/// 4-step patient registration flow.
///
/// Steps:
/// 1. Personal data (name, phone, DOB, assigned doctor)
/// 2. Clinical data (weight, height, comorbidities + BMI)
/// 3. Medical history (allergies, previous surgeries)
/// 4. Consent (informed consent + privacy policy)
///
/// Uses Cubit (not BLoC) because the flow is strictly linear with no
/// event-driven branching.
class PatientRegistrationCubit extends Cubit<PatientRegistrationState> {
  final PatientRepositoryImpl _repository;
  final String userId;

  PatientRegistrationCubit({
    required PatientRepositoryImpl repository,
    required this.userId,
  })  : _repository = repository,
        super(const PatientRegistrationState());

  // ---------------------------------------------------------------------------
  // Step 1: Personal data + doctor assignment
  // ---------------------------------------------------------------------------

  void updateName(String name) =>
      emit(state.copyWith(name: name, clearError: true));

  void updatePhone(String phone) =>
      emit(state.copyWith(phone: phone, clearError: true));

  void updateDateOfBirth(DateTime dob) =>
      emit(state.copyWith(dateOfBirth: dob, clearError: true));

  /// Loads the list of available doctors for the current clinical centre.
  /// Called once when Step 1 is first rendered.
  Future<void> loadDoctors() async {
    if (state.isDoctorsLoading || state.availableDoctors.isNotEmpty) return;
    emit(state.copyWith(isDoctorsLoading: true));
    final doctors = await _repository.fetchDoctors();
    emit(state.copyWith(availableDoctors: doctors, isDoctorsLoading: false));
  }

  /// Sets the selected doctor. Pass [null] to clear the selection.
  void setDoctor(String? id) =>
      emit(state.copyWith(selectedDoctorId: id));

  void nextFromPersonalData() {
    if (!state.step1Valid) {
      emit(state.copyWith(
          errorMessage: 'Ingresa tu nombre completo (mínimo 3 caracteres).'));
      return;
    }
    // Validate Chilean mobile phone format (+569XXXXXXXX) when provided.
    final phone = state.phone.trim();
    final phoneIsBlank = phone.isEmpty || phone == '+569';
    if (!phoneIsBlank && !RegExp(r'^\+569\d{8}$').hasMatch(phone)) {
      emit(state.copyWith(
          errorMessage:
              'El teléfono debe tener el formato +569 seguido de 8 dígitos (ej: +56912345678).'));
      return;
    }
    // Doctor is required when the list has loaded successfully.
    if (state.availableDoctors.isNotEmpty && state.selectedDoctorId == null) {
      emit(state.copyWith(
          errorMessage:
              'Debes seleccionar tu médico de cabecera para continuar.'));
      return;
    }
    emit(state.copyWith(
      currentStep: RegistrationStep.clinicalData,
      clearError: true,
    ));
  }

  // ---------------------------------------------------------------------------
  // Step 2: Clinical data
  // ---------------------------------------------------------------------------

  void updateWeight(double? weight) =>
      emit(state.copyWith(weightKg: weight, clearError: true));

  void updateHeight(double? height) =>
      emit(state.copyWith(heightCm: height, clearError: true));

  void toggleComorbidity(String condition) {
    final current = List<String>.from(state.comorbidities);
    if (current.contains(condition)) {
      current.remove(condition);
    } else {
      current.add(condition);
    }
    emit(state.copyWith(comorbidities: current));
  }

  void nextFromClinicalData() {
    if (!state.step2Valid) {
      emit(state.copyWith(
          errorMessage:
              'Ingresa tu peso y estatura para calcular el IMC.'));
      return;
    }
    emit(state.copyWith(
      currentStep: RegistrationStep.medicalHistory,
      clearError: true,
    ));
  }

  // ---------------------------------------------------------------------------
  // Step 3: Medical history (allergies + previous surgeries)
  // ---------------------------------------------------------------------------

  void addAllergy(String allergy) {
    final trimmed = allergy.trim();
    if (trimmed.isEmpty) return;
    final current = List<String>.from(state.allergies);
    if (!current.contains(trimmed)) {
      current.add(trimmed);
      emit(state.copyWith(allergies: current, clearError: true));
    }
  }

  void removeAllergy(String allergy) {
    final current = List<String>.from(state.allergies)..remove(allergy);
    emit(state.copyWith(allergies: current));
  }

  void addPreviousSurgery(String surgery) {
    final trimmed = surgery.trim();
    if (trimmed.isEmpty) return;
    final current = List<String>.from(state.previousSurgeries);
    if (!current.contains(trimmed)) {
      current.add(trimmed);
      emit(state.copyWith(previousSurgeries: current, clearError: true));
    }
  }

  void removePreviousSurgery(String surgery) {
    final current = List<String>.from(state.previousSurgeries)..remove(surgery);
    emit(state.copyWith(previousSurgeries: current));
  }

  // ---------------------------------------------------------------------------
  // Step 3: Previous treatments (weight-loss history — IFSO 2022)
  // ---------------------------------------------------------------------------

  void togglePreviousTreatment(String treatment) {
    final current = List<String>.from(state.previousTreatments);
    if (current.contains(treatment)) {
      current.remove(treatment);
    } else {
      current.add(treatment);
    }
    emit(state.copyWith(previousTreatments: current));
  }

  void addPreviousTreatment(String treatment) {
    final trimmed = treatment.trim();
    if (trimmed.isEmpty) return;
    final current = List<String>.from(state.previousTreatments);
    if (!current.contains(trimmed)) {
      current.add(trimmed);
      emit(state.copyWith(previousTreatments: current, clearError: true));
    }
  }

  void removePreviousTreatment(String treatment) {
    final current = List<String>.from(state.previousTreatments)
      ..remove(treatment);
    emit(state.copyWith(previousTreatments: current));
  }

  void nextFromMedicalHistory() {
    // Medical history is always optional — proceed directly to consent
    emit(state.copyWith(
      currentStep: RegistrationStep.consent,
      clearError: true,
    ));
  }

  // ---------------------------------------------------------------------------
  // Step 4: Consent
  // ---------------------------------------------------------------------------

  void toggleConsent(bool value) =>
      emit(state.copyWith(consentAccepted: value, clearError: true));

  void togglePrivacy(bool value) =>
      emit(state.copyWith(privacyAccepted: value, clearError: true));

  // ---------------------------------------------------------------------------
  // Submit
  // ---------------------------------------------------------------------------

  Future<void> submit() async {
    if (!state.step4Valid) {
      emit(state.copyWith(
          errorMessage:
              'Debes aceptar el consentimiento informado y la política de privacidad.'));
      return;
    }

    emit(state.copyWith(isLoading: true, clearError: true));

    final patient = PatientEntity(
      id: '',
      userId: userId,
      name: state.name.trim(),
      // Treat bare prefix "+569" as no phone provided.
      phone: (state.phone.trim().isEmpty || state.phone.trim() == '+569')
          ? null
          : state.phone.trim(),
      dateOfBirth: state.dateOfBirth,
      bmi: state.bmi,
      weightKg: state.weightKg,
      heightCm: state.heightCm,
      comorbidities: state.comorbidities,
      allergies: state.allergies,
      previousSurgeries: state.previousSurgeries,
      previousTreatments: state.previousTreatments,
      lifecycleStage: PatientLifecycleStage.candidate,
      candidacyStatus: PatientCandidacyStatus.pending,
      assignedDoctorId: state.selectedDoctorId,
      updatedAt: DateTime.now(),
    );

    final result = await _repository.createPatient(patient);
    result.fold(
      (failure) => emit(state.copyWith(
        isLoading: false,
        errorMessage: failure.message,
      )),
      (_) => emit(state.copyWith(isLoading: false, isComplete: true)),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  void goBack() {
    switch (state.currentStep) {
      case RegistrationStep.clinicalData:
        emit(state.copyWith(
            currentStep: RegistrationStep.personalData, clearError: true));
      case RegistrationStep.medicalHistory:
        emit(state.copyWith(
            currentStep: RegistrationStep.clinicalData, clearError: true));
      case RegistrationStep.consent:
        emit(state.copyWith(
            currentStep: RegistrationStep.medicalHistory, clearError: true));
      case RegistrationStep.personalData:
        break;
    }
  }
}
