import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/api.dart';
import '../models/penanganan_model.dart';

class PenangananState {
  final PenangananDashboardModel data;
  final bool isLoading;
  final String? error;

  const PenangananState({
    required this.data,
    this.isLoading = false,
    this.error,
  });

  PenangananState copyWith({
    PenangananDashboardModel? data,
    bool? isLoading,
    String? error,
  }) {
    return PenangananState(
      data: data ?? this.data,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PenangananCubit extends Cubit<PenangananState> {
  final Api api;

  PenangananCubit({required this.api})
      : super(PenangananState(data: PenangananDashboardModel.initial()));

  Future<void> loadPenanganan() async {
    emit(state.copyWith(isLoading: true, error: null));
    try {
      final res = await api.request('/penanganan');
      final raw = res['data'] as Map<String, dynamic>?;
      if (isClosed) return;
      if (raw != null) {
        emit(state.copyWith(
          data: PenangananDashboardModel.fromJson(raw),
          isLoading: false,
        ));
      } else {
        emit(state.copyWith(isLoading: false));
      }
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<String?> assignTeam({
    required String location,
    required String title,
    required String teamCode,
    required String teamName,
    required bool isCritical,
  }) async {
    try {
      final res = await api.request(
        '/penanganan',
        body: {
          'location': location,
          'title': title,
          'team_code': teamCode,
          'team_name': teamName,
          'is_critical': isCritical,
        },
      );
      final raw = res['data'] as Map<String, dynamic>?;
      if (isClosed) return null;
      if (raw != null) {
        emit(state.copyWith(data: PenangananDashboardModel.fromJson(raw)));
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
