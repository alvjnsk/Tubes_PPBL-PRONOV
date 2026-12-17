import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/api.dart';
import '../models/flood_dashboard_model.dart';

class DashboardState {
  final FloodDashboardModel data;
  final bool isLoading;
  final String? error;

  const DashboardState({
    required this.data,
    this.isLoading = false,
    this.error,
  });

  DashboardState copyWith({
    FloodDashboardModel? data,
    bool? isLoading,
    String? error,
  }) {
    return DashboardState(
      data: data ?? this.data,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class DashboardCubit extends Cubit<DashboardState> {
  final Api api;

  DashboardCubit({required this.api})
      : super(DashboardState(data: FloodDashboardModel.initial()));

  Future<void> loadDashboard([String? location]) async {
    final target = (location != null && location.isNotEmpty)
        ? location
        : state.data.locationName;

    emit(state.copyWith(isLoading: true, error: null));
    try {
      final encoded = Uri.encodeQueryComponent(target);
      final res = await api.request('/pantau?lokasi=$encoded');
      final raw = res['data'] as Map<String, dynamic>?;
      if (isClosed) return;
      if (raw != null) {
        emit(state.copyWith(
          data: FloodDashboardModel.fromJson(raw),
          isLoading: false,
        ));
      } else {
        emit(state.copyWith(isLoading: false, error: 'Belum ada data untuk wilayah ini.'));
      }
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<String> sendEarlyWarning() async {
    try {
      final res = await api.request(
        '/pantau/peringatan-dini',
        body: {'location_name': state.data.locationName},
      );
      return res['message']?.toString() ?? 'Peringatan dini terkirim';
    } catch (e) {
      return 'Gagal mengirim peringatan: $e';
    }
  }
}
