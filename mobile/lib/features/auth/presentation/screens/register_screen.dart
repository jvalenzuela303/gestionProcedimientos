import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_router.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../bloc/auth_bloc.dart';

/// User registration screen — always registers as patient.
/// Doctors are created from the admin panel, not from this public form.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  // FocusNodes para navegación entre campos y apertura automática del teclado
  final _nameFocusNode    = FocusNode();
  final _emailFocusNode   = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _confirmFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // autofocus is set directly on the first AppTextField (see build).
    // Avoid requesting focus here — the addPostFrameCallback fires during
    // the route push animation on Android and the IME gets dismissed
    // before it can fully open.
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _nameFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
          RegisterRequested(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            displayName: _nameController.text.trim(),
            role: 'patient',
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Crear cuenta'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.go(AppRoutes.login),
        ),
      ),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Authenticated) {
            if (state.user.isDoctor) {
              context.go(AppRoutes.doctorDashboard);
            } else {
              context.go(AppRoutes.patientDashboard);
            }
          }
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppTheme.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.spaceLG),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cuéntanos sobre ti',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppTheme.spaceSM),
                  Text(
                    'Completa los datos para crear tu cuenta de paciente.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                  ),
                  const SizedBox(height: AppTheme.spaceLG),

                  AppTextField(
                    label: 'Nombre completo',
                    hint: 'Ej: María García López',
                    controller: _nameController,
                    focusNode: _nameFocusNode,
                    autofocus: true,
                    prefixIcon: Icons.person_outline,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => FocusScope.of(context).requestFocus(_emailFocusNode),
                    validator: (v) {
                      if (v == null || v.trim().length < 3) {
                        return 'Ingresa tu nombre completo';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppTheme.spaceMD),
                  AppTextField(
                    label: 'Correo electrónico',
                    hint: 'tu@ejemplo.com',
                    controller: _emailController,
                    focusNode: _emailFocusNode,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: Icons.email_outlined,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => FocusScope.of(context).requestFocus(_passwordFocusNode),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Ingresa tu correo';
                      final r = RegExp(
                          r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
                      if (!r.hasMatch(v.trim())) return 'Correo inválido';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppTheme.spaceMD),
                  AppTextField(
                    label: 'Contraseña',
                    hint: 'Mínimo 8 caracteres',
                    controller: _passwordController,
                    focusNode: _passwordFocusNode,
                    obscureText: true,
                    prefixIcon: Icons.lock_outline,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) => FocusScope.of(context).requestFocus(_confirmFocusNode),
                    validator: (v) {
                      if (v == null || v.length < 8) {
                        return 'Mínimo 8 caracteres';
                      }
                      final hasUpper = v.contains(RegExp(r'[A-Z]'));
                      final hasDigit = v.contains(RegExp(r'\d'));
                      if (!hasUpper || !hasDigit) {
                        return 'Incluye al menos una mayúscula y un número';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppTheme.spaceMD),
                  AppTextField(
                    label: 'Confirmar contraseña',
                    hint: 'Repite tu contraseña',
                    controller: _confirmController,
                    focusNode: _confirmFocusNode,
                    obscureText: true,
                    prefixIcon: Icons.lock_outline,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    validator: (v) {
                      if (v != _passwordController.text) {
                        return 'Las contraseñas no coinciden';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppTheme.spaceXL),

                  BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, state) {
                      return AppButton(
                        label: 'Crear cuenta',
                        onPressed: _submit,
                        isLoading: state is AuthLoading,
                        leadingIcon: Icons.person_add_outlined,
                      );
                    },
                  ),
                  const SizedBox(height: AppTheme.spaceMD),
                  _buildLoginLink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Ya tienes cuenta?',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
        ),
        TextButton(
          onPressed: () => context.go(AppRoutes.login),
          child: const Text('Inicia sesión'),
        ),
      ],
    );
  }
}

