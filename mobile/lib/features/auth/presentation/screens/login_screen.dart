import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_router.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../bloc/auth_bloc.dart';

/// Login screen with email/password form, error display, and navigation to register.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  // IME primer: an Offstage dummy field that auto-focuses on load.
  //
  // On Android 12+ (API 31+) the very first setClient()+showSoftInput() is
  // cancelled at PHASE_CLIENT_APPLY_ANIMATION.  The fix is to ensure the
  // first real tap is a FOCUS TRANSFER rather than a first-focus request.
  //
  // Sequence with the dummy field:
  //   1. Screen loads → autofocus fires on _primerFocus → setClient(dummy)
  //      → showSoftInput() is cancelled (offstage, no visual effect — OK).
  //   2. User taps email/password → clearClient(dummy) [internally calls
  //      hideSoftInputFromWindow()] → setClient(real) → showSoftInput() ✓
  //      This is the hide→show path confirmed to work.
  final _primerFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (kMockMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _emailController.text = kMockEmail;
        _passwordController.text = kMockPassword;
        _submit();
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _primerFocus.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
          LoginRequested(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Authenticated) {
            if (state.user.isAdmin) {
              context.go(AppRoutes.adminDashboard);
            } else if (state.user.isDoctor) {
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
          child: Stack(
            children: [
              // Offstage IME primer — see _primerFocus comment above.
              Offstage(
                child: TextField(
                  focusNode: _primerFocus,
                  autofocus: true,
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceLG,
                  vertical: AppTheme.spaceXXL,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: AppTheme.spaceXXL),
                    _buildForm(),
                    const SizedBox(height: AppTheme.spaceLG),
                    _buildDevFill(),
                    const SizedBox(height: AppTheme.spaceMD),
                    _buildRegisterLink(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            gradient: AppTheme.brandGradient,
            borderRadius: AppTheme.borderRadiusMD,
          ),
          child: const Icon(
            Icons.local_hospital_outlined,
            color: Colors.white,
            size: 34,
          ),
        ),
        const SizedBox(height: AppTheme.spaceLG),
        ShaderMask(
          shaderCallback: (bounds) =>
              AppTheme.brandGradient.createShader(bounds),
          blendMode: BlendMode.srcIn,
          child: Text(
            'Bienvenido',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white, // masked by gradient
                ),
          ),
        ),
        const SizedBox(height: AppTheme.spaceXS),
        Text(
          'Inicia sesión para continuar con tu tratamiento.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.textSecondary,
              ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          AppTextField(
            label: 'Correo electrónico',
            hint: 'tu@ejemplo.com',
            controller: _emailController,
            focusNode: _emailFocus,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            prefixIcon: Icons.email_outlined,
            onSubmitted: (_) => _passwordFocus.requestFocus(),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Ingresa tu correo electrónico';
              }
              final emailRegex =
                  RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
              if (!emailRegex.hasMatch(value.trim())) {
                return 'Correo electrónico inválido';
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.spaceMD),
          AppTextField(
            label: 'Contraseña',
            hint: 'Mínimo 8 caracteres',
            controller: _passwordController,
            focusNode: _passwordFocus,
            obscureText: true,
            textInputAction: TextInputAction.done,
            prefixIcon: Icons.lock_outline,
            onSubmitted: (_) => _submit(),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Ingresa tu contraseña';
              }
              if (value.length < 8) {
                return 'La contraseña debe tener al menos 8 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: AppTheme.spaceSM),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                // Forgot password flow — future implementation
              },
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          BlocBuilder<AuthBloc, AuthState>(
            buildWhen: (p, c) =>
                c is AuthLoading || c is Authenticated || c is AuthError || c is Unauthenticated,
            builder: (context, state) {
              return AppButton(
                label: 'Iniciar sesión',
                onPressed: _submit,
                isLoading: state is AuthLoading,
                leadingIcon: Icons.login,
              );
            },
          ),
        ],
      ),
    );
  }

  /// Dev-only helper: pre-fills test credentials with one tap.
  /// Compiled out in release builds (kDebugMode = false).
  Widget _buildDevFill() {
    if (!kDebugMode) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange,
                    side: const BorderSide(color: Colors.orange),
                  ),
                  icon: const Icon(Icons.medical_services_outlined, size: 16),
                  label: const Text('DEV: doctor'),
                  onPressed: () {
                    _emailController.text = kMockEmail;
                    _passwordController.text = kMockPassword;
                  },
                ),
              ),
              const SizedBox(width: AppTheme.spaceSM),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.teal,
                    side: const BorderSide(color: Colors.teal),
                  ),
                  icon: const Icon(Icons.person_outlined, size: 16),
                  label: const Text('DEV: paciente'),
                  onPressed: () {
                    _emailController.text = kMockPatientEmail;
                    _passwordController.text = kMockPatientPassword;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceXS),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.deepPurple,
                side: const BorderSide(color: Colors.deepPurple),
              ),
              icon: const Icon(Icons.admin_panel_settings_outlined, size: 16),
              label: const Text('DEV: administrador'),
              onPressed: () {
                _emailController.text = kMockAdminEmail;
                _passwordController.text = kMockAdminPassword;
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '¿No tienes cuenta?',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
        ),
        TextButton(
          onPressed: () => context.go(AppRoutes.register),
          child: const Text('Regístrate'),
        ),
      ],
    );
  }
}
