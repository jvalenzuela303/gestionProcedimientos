import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/clinical_center_entity.dart';
import '../cubit/admin_cubit.dart';

/// Full-screen form to create a new doctor account.
///
/// Navigated to via [AppRoutes.adminNewDoctor] (outside the admin shell).
/// On [AdminOperationSuccess], pops back to the doctor list.
class AdminNewDoctorScreen extends StatefulWidget {
  const AdminNewDoctorScreen({super.key});

  @override
  State<AdminNewDoctorScreen> createState() => _AdminNewDoctorScreenState();
}

class _AdminNewDoctorScreenState extends State<AdminNewDoctorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _specialtyController = TextEditingController();

  String? _selectedCenterId;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // Ensure centers are loaded for the dropdown.
    final state = context.read<AdminCubit>().state;
    if (state is AdminInitial) {
      context.read<AdminCubit>().loadAll();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _specialtyController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AdminCubit>().createDoctor(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          displayName: _nameController.text.trim().isEmpty
              ? null
              : _nameController.text.trim(),
          specialty: _specialtyController.text.trim().isEmpty
              ? null
              : _specialtyController.text.trim(),
          initialCenterId: _selectedCenterId,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AdminCubit, AdminState>(
      listener: (context, state) {
        if (state is AdminOperationSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.riskLow,
            ),
          );
          Navigator.of(context).pop();
        } else if (state is AdminError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.error,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          backgroundColor: AppTheme.surface,
          title: const Text('Nuevo Medico'),
        ),
        body: BlocBuilder<AdminCubit, AdminState>(
          builder: (context, state) {
            final centers =
                state is AdminLoaded ? state.centers : <ClinicalCenterEntity>[];
            final isLoading = state is AdminLoading;

            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppTheme.spaceMD),
                children: [
                  // Display name
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo (requerido)',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'El nombre es requerido'
                        : null,
                  ),
                  const SizedBox(height: AppTheme.spaceMD),

                  // Email
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'Correo electronico',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'El correo es requerido';
                      }
                      final emailRx = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
                      if (!emailRx.hasMatch(v.trim())) {
                        return 'Formato de correo invalido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppTheme.spaceMD),

                  // Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Contrasena (min. 8 caracteres)',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'La contrasena es requerida';
                      if (v.length < 8) return 'Minimo 8 caracteres';
                      if (!RegExp(r'[A-Z]').hasMatch(v)) {
                        return 'Debe incluir al menos una mayuscula';
                      }
                      if (!RegExp(r'[0-9]').hasMatch(v)) {
                        return 'Debe incluir al menos un numero';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppTheme.spaceMD),

                  // Specialty (optional)
                  TextFormField(
                    controller: _specialtyController,
                    decoration: const InputDecoration(
                      labelText: 'Especialidad (opcional)',
                      prefixIcon: Icon(Icons.medical_services_outlined),
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppTheme.spaceMD),

                  // Initial center dropdown
                  if (centers.isNotEmpty)
                    DropdownButtonFormField<String>(
                      value: _selectedCenterId,
                      decoration: const InputDecoration(
                        labelText: 'Centro inicial (opcional)',
                        prefixIcon: Icon(Icons.local_hospital_outlined),
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('Sin centro inicial'),
                        ),
                        ...centers.map(
                          (c) => DropdownMenuItem<String>(
                            value: c.id,
                            child: Text(c.name),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setState(() => _selectedCenterId = v),
                    ),
                  const SizedBox(height: AppTheme.spaceLG),

                  // Submit
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: isLoading ? null : _submit,
                      child: isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Crear Medico',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
