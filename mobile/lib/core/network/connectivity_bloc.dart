import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

abstract class ConnectivityEvent extends Equatable {
  const ConnectivityEvent();

  @override
  List<Object?> get props => [];
}

/// Fired when the OS connectivity state changes.
class ConnectivityChanged extends ConnectivityEvent {
  final List<ConnectivityResult> results;

  const ConnectivityChanged(this.results);

  @override
  List<Object?> get props => [results];
}

/// Fired when a manual re-check is requested (e.g., user taps "Retry").
class ConnectivityCheckRequested extends ConnectivityEvent {
  const ConnectivityCheckRequested();
}

// ---------------------------------------------------------------------------
// States
// ---------------------------------------------------------------------------

abstract class ConnectivityState extends Equatable {
  const ConnectivityState();

  @override
  List<Object?> get props => [];
}

/// Initial state — connectivity has not been determined yet.
class ConnectivityInitial extends ConnectivityState {
  const ConnectivityInitial();
}

/// Device has network access AND backend is reachable.
class ConnectivityOnline extends ConnectivityState {
  const ConnectivityOnline();
}

/// Device has a network interface but backend ping failed (captive portal, etc.).
class ConnectivityNetworkOnlyNoBackend extends ConnectivityState {
  const ConnectivityNetworkOnlyNoBackend();
}

/// Device has no network interface at all.
class ConnectivityOffline extends ConnectivityState {
  const ConnectivityOffline();
}

// ---------------------------------------------------------------------------
// BLoC
// ---------------------------------------------------------------------------

/// Monitors real connectivity by combining:
/// 1. `connectivity_plus` for OS-level network interface detection.
/// 2. A backend ping to confirm the API server is reachable.
///
/// This prevents false positives (e.g., Wi-Fi connected but captive portal).
class ConnectivityBloc extends Bloc<ConnectivityEvent, ConnectivityState> {
  final Connectivity _connectivity;
  final String _pingUrl;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  /// [pingUrl]: A lightweight endpoint on the backend (e.g., GET /health).
  ConnectivityBloc({
    Connectivity? connectivity,
    required String pingUrl,
  })  : _connectivity = connectivity ?? Connectivity(),
        _pingUrl = pingUrl,
        super(const ConnectivityInitial()) {
    on<ConnectivityChanged>(_onConnectivityChanged);
    on<ConnectivityCheckRequested>(_onCheckRequested);

    _subscription = _connectivity.onConnectivityChanged.listen(
      (results) => add(ConnectivityChanged(results)),
    );

    // Perform initial check
    add(const ConnectivityCheckRequested());
  }

  Future<void> _onConnectivityChanged(
    ConnectivityChanged event,
    Emitter<ConnectivityState> emit,
  ) async {
    final hasInterface = event.results.any(
      (r) =>
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet,
    );

    if (!hasInterface) {
      emit(const ConnectivityOffline());
      return;
    }

    final backendReachable = await _pingBackend();
    emit(backendReachable
        ? const ConnectivityOnline()
        : const ConnectivityNetworkOnlyNoBackend());
  }

  Future<void> _onCheckRequested(
    ConnectivityCheckRequested event,
    Emitter<ConnectivityState> emit,
  ) async {
    final results = await _connectivity.checkConnectivity();
    final hasInterface = results.any(
      (r) =>
          r == ConnectivityResult.mobile ||
          r == ConnectivityResult.wifi ||
          r == ConnectivityResult.ethernet,
    );

    if (!hasInterface) {
      emit(const ConnectivityOffline());
      return;
    }

    final backendReachable = await _pingBackend();
    emit(backendReachable
        ? const ConnectivityOnline()
        : const ConnectivityNetworkOnlyNoBackend());
  }

  Future<bool> _pingBackend() async {
    try {
      final dio = Dio();
      final response = await dio.get(
        _pingUrl,
        options: Options(
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      );
      return response.statusCode != null && response.statusCode! < 500;
    } catch (_) {
      return false;
    }
  }

  /// Returns true if the current state represents full online connectivity.
  bool get isOnline => state is ConnectivityOnline;

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
