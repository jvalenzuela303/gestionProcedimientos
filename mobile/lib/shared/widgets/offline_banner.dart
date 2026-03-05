import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/connectivity_bloc.dart';
import '../../core/theme/app_theme.dart';

/// Persistent non-intrusive banner displayed when the device is offline.
///
/// Slides in from the top with an animation. Never blocks the patient from
/// interacting with the app — data is saved locally and synced automatically.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityBloc, ConnectivityState>(
      buildWhen: (previous, current) => previous.runtimeType != current.runtimeType,
      builder: (context, state) {
        final isOffline = state is ConnectivityOffline ||
            state is ConnectivityNetworkOnlyNoBackend;

        return AnimatedSlide(
          offset: isOffline ? Offset.zero : const Offset(0, -1),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
          child: AnimatedOpacity(
            opacity: isOffline ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 250),
            child: _BannerContent(
              isNetworkOnly: state is ConnectivityNetworkOnlyNoBackend,
            ),
          ),
        );
      },
    );
  }
}

class _BannerContent extends StatelessWidget {
  final bool isNetworkOnly;

  const _BannerContent({required this.isNetworkOnly});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: isNetworkOnly
          ? AppTheme.warning.withAlpha(230)
          : const Color(0xFF37474F),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        bottom: 10,
        left: AppTheme.spaceMD,
        right: AppTheme.spaceMD,
      ),
      child: Row(
        children: [
          Icon(
            isNetworkOnly ? Icons.wifi_off : Icons.cloud_off,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Text(
              isNetworkOnly
                  ? 'Servidor no disponible. Los datos se guardarán localmente.'
                  : 'Sin conexión. Trabajando en modo offline.',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              context.read<ConnectivityBloc>().add(
                    const ConnectivityCheckRequested(),
                  );
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceSM,
                vertical: AppTheme.spaceXS,
              ),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Reintentar',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wrapper that stacks an [OfflineBanner] above the page content.
/// Use in individual screens that need offline indication.
class WithOfflineBanner extends StatelessWidget {
  final Widget child;

  const WithOfflineBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const OfflineBanner(),
        Expanded(child: child),
      ],
    );
  }
}
