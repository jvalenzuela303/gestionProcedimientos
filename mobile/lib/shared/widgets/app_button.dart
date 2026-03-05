import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Button variant enum.
enum AppButtonVariant { primary, secondary, danger, ghost }

/// Reusable button component with loading state, icon support, and accessibility.
///
/// Automatically shows a [CircularProgressIndicator] when [isLoading] is true
/// and disables interaction. Sized to a minimum tap target of 48dp per WCAG 2.5.8.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final AppButtonVariant variant;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final double? width;
  final double height;
  final bool expanded;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.variant = AppButtonVariant.primary,
    this.leadingIcon,
    this.trailingIcon,
    this.width,
    this.height = 52,
    this.expanded = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    Widget buttonChild = _buildChild(context);

    switch (variant) {
      case AppButtonVariant.primary:
        return _buildSized(
          ElevatedButton(
            onPressed: effectiveOnPressed,
            child: buttonChild,
          ),
        );
      case AppButtonVariant.secondary:
        return _buildSized(
          OutlinedButton(
            onPressed: effectiveOnPressed,
            child: buttonChild,
          ),
        );
      case AppButtonVariant.danger:
        return _buildSized(
          ElevatedButton(
            onPressed: effectiveOnPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: AppTheme.onError,
            ),
            child: buttonChild,
          ),
        );
      case AppButtonVariant.ghost:
        return _buildSized(
          TextButton(
            onPressed: effectiveOnPressed,
            child: buttonChild,
          ),
        );
    }
  }

  Widget _buildChild(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        height: 22,
        width: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(
            variant == AppButtonVariant.secondary
                ? AppTheme.primary
                : AppTheme.onPrimary,
          ),
        ),
      );
    }

    final List<Widget> children = [];
    if (leadingIcon != null) {
      children.add(Icon(leadingIcon, size: 20));
      children.add(const SizedBox(width: AppTheme.spaceSM));
    }
    children.add(Text(label));
    if (trailingIcon != null) {
      children.add(const SizedBox(width: AppTheme.spaceSM));
      children.add(Icon(trailingIcon, size: 20));
    }

    if (children.length == 1) return children.first;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: children,
    );
  }

  Widget _buildSized(Widget button) {
    return SizedBox(
      width: expanded ? double.infinity : width,
      height: height,
      child: button,
    );
  }
}
