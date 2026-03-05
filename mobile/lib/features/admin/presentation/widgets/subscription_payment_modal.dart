import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

// ---------------------------------------------------------------------------
// Entry point — llama desde el dashboard
// ---------------------------------------------------------------------------
void showSubscriptionPaymentModal(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _SubscriptionPaymentSheet(),
  );
}

// ---------------------------------------------------------------------------
// Sheet principal
// ---------------------------------------------------------------------------
class _SubscriptionPaymentSheet extends StatefulWidget {
  const _SubscriptionPaymentSheet();

  @override
  State<_SubscriptionPaymentSheet> createState() =>
      _SubscriptionPaymentSheetState();
}

class _SubscriptionPaymentSheetState extends State<_SubscriptionPaymentSheet> {
  _Plan? _selectedPlan;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // ── Drag handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceSM),
                decoration: BoxDecoration(
                  color: AppTheme.textDisabled,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // ── Cuerpo con scroll
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    AppTheme.spaceMD,
                    AppTheme.spaceXS,
                    AppTheme.spaceMD,
                    AppTheme.spaceLG,
                  ),
                  children: [
                    _buildHeader(),
                    const SizedBox(height: AppTheme.spaceLG),
                    _buildCurrentPlanBanner(),
                    const SizedBox(height: AppTheme.spaceLG),
                    _buildSectionTitle('Planes disponibles'),
                    const SizedBox(height: AppTheme.spaceMD),
                    ..._Plan.values.map(
                      (plan) => Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppTheme.spaceSM),
                        child: _PlanCard(
                          plan: plan,
                          isSelected: _selectedPlan == plan,
                          onTap: () =>
                              setState(() => _selectedPlan = plan),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spaceLG),
                    _buildSectionTitle('Metodo de pago'),
                    const SizedBox(height: AppTheme.spaceSM),
                    _buildPaymentMethodPlaceholder(),
                    const SizedBox(height: AppTheme.spaceLG),
                    _buildComingSoonNote(),
                  ],
                ),
              ),
              // ── Footer con acciones
              _buildFooter(context),
            ],
          ),
        );
      },
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: _kAccent.withAlpha(25),
            borderRadius: AppTheme.borderRadiusMD,
          ),
          child: const Icon(Icons.credit_card_rounded,
              color: _kAccent, size: 26),
        ),
        const SizedBox(width: AppTheme.spaceMD),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Suscripcion y Pagos',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                'Gestiona tu plan y metodo de pago',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Banner plan actual ───────────────────────────────────────────────────

  Widget _buildCurrentPlanBanner() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: AppTheme.borderRadiusMD,
        border: Border.all(color: _kAccent.withAlpha(60)),
      ),
      child: Row(
        children: [
          const Icon(Icons.workspace_premium_rounded,
              color: _kAccent, size: 28),
          const SizedBox(width: AppTheme.spaceSM),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan actual',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                Text(
                  'Sin plan activo',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceSM, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.warning.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.warning.withAlpha(80)),
            ),
            child: const Text(
              'Sin plan',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Sección de metodo de pago (placeholder) ──────────────────────────────

  Widget _buildPaymentMethodPlaceholder() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: AppTheme.borderRadiusMD,
        border: Border.all(
          color: AppTheme.textDisabled.withAlpha(80),
          style: BorderStyle.solid,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.textDisabled.withAlpha(40),
              borderRadius: AppTheme.borderRadiusSM,
            ),
            child: const Icon(Icons.lock_outline_rounded,
                color: AppTheme.textDisabled, size: 20),
          ),
          const SizedBox(width: AppTheme.spaceMD),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Agregar metodo de pago',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDisabled,
                ),
              ),
              Text(
                'Disponible proximamente',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: AppTheme.textDisabled,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Nota "Proxima funcionalidad" ─────────────────────────────────────────

  Widget _buildComingSoonNote() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      decoration: BoxDecoration(
        color: AppTheme.info.withAlpha(15),
        borderRadius: AppTheme.borderRadiusMD,
        border: Border.all(color: AppTheme.info.withAlpha(60)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded,
              color: AppTheme.info, size: 20),
          SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Text(
              'El modulo de pagos esta en desarrollo. Pronto podras gestionar tu suscripcion directamente desde aqui.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: AppTheme.info,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Titulo de seccion ────────────────────────────────────────────────────

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppTheme.textPrimary,
      ),
    );
  }

  // ── Footer ───────────────────────────────────────────────────────────────

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceMD,
        AppTheme.spaceSM,
        AppTheme.spaceMD,
        AppTheme.spaceMD,
      ),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
          ),
          const SizedBox(width: AppTheme.spaceMD),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              // Deshabilitado hasta que se implemente la lógica de pagos
              onPressed: null,
              icon: const Icon(Icons.rocket_launch_rounded, size: 18),
              label: const Text('Actualizar plan'),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Enum de planes
// ---------------------------------------------------------------------------
enum _Plan { basico, profesional, enterprise }

extension _PlanExtension on _Plan {
  String get displayName => switch (this) {
        _Plan.basico => 'Basico',
        _Plan.profesional => 'Profesional',
        _Plan.enterprise => 'Enterprise',
      };

  String get price => switch (this) {
        _Plan.basico => '\$29',
        _Plan.profesional => '\$79',
        _Plan.enterprise => '\$199',
      };

  String get period => '/mes';

  String get description => switch (this) {
        _Plan.basico => 'Ideal para clinicas pequeñas',
        _Plan.profesional => 'Para equipos en crecimiento',
        _Plan.enterprise => 'Solucion empresarial completa',
      };

  List<String> get features => switch (this) {
        _Plan.basico => [
            '1 centro clinico',
            'Hasta 5 medicos',
            '50 pacientes activos',
            'Soporte por email',
          ],
        _Plan.profesional => [
            'Hasta 3 centros clinicos',
            'Hasta 20 medicos',
            'Pacientes ilimitados',
            'IA clinica (Ollama)',
            'Soporte prioritario',
          ],
        _Plan.enterprise => [
            'Centros ilimitados',
            'Medicos ilimitados',
            'Pacientes ilimitados',
            'IA clinica avanzada',
            'Soporte 24/7 dedicado',
            'SLA garantizado',
          ],
      };

  bool get isRecommended => this == _Plan.profesional;

  Color get accentColor => switch (this) {
        _Plan.basico => AppTheme.primary,
        _Plan.profesional => _kAccent,
        _Plan.enterprise => AppTheme.secondary,
      };
}

// ---------------------------------------------------------------------------
// Widget de tarjeta de plan
// ---------------------------------------------------------------------------
class _PlanCard extends StatelessWidget {
  final _Plan plan;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = plan.accentColor;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        decoration: BoxDecoration(
          color: isSelected ? color.withAlpha(18) : AppTheme.surface,
          borderRadius: AppTheme.borderRadiusMD,
          border: Border.all(
            color: isSelected ? color : AppTheme.textDisabled.withAlpha(80),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withAlpha(30),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Cabecera del plan
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            plan.displayName,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: isSelected ? color : AppTheme.textPrimary,
                            ),
                          ),
                          if (plan.isRecommended) ...[
                            const SizedBox(width: AppTheme.spaceXS),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: color.withAlpha(30),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'RECOMENDADO',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        plan.description,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // ── Precio
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      plan.price,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: isSelected ? color : AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      plan.period,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            // ── Divisor
            Padding(
              padding:
                  const EdgeInsets.symmetric(vertical: AppTheme.spaceSM),
              child: Divider(
                color: isSelected
                    ? color.withAlpha(60)
                    : AppTheme.textDisabled.withAlpha(60),
                height: 1,
              ),
            ),
            // ── Lista de caracteristicas
            ...plan.features.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16,
                      color: isSelected ? color : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: AppTheme.spaceXS),
                    Text(
                      f,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: isSelected
                            ? AppTheme.textPrimary
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ── Radio de seleccion
            const SizedBox(height: AppTheme.spaceSM),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: isSelected
                      ? Icon(Icons.radio_button_checked_rounded,
                          key: const ValueKey('checked'),
                          color: color,
                          size: 22)
                      : const Icon(Icons.radio_button_unchecked_rounded,
                          key: ValueKey('unchecked'),
                          color: AppTheme.textDisabled,
                          size: 22),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Color de acento para pagos (teal financiero)
// ---------------------------------------------------------------------------
const Color _kAccent = Color(0xFF00838F);
