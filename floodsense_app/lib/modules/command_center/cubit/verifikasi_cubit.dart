import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/api.dart';
import '../models/verifikasi_model.dart';

class VerifikasiState {
  final List<LaporanWargaModel> reports;
  final int selectedFilterTab; // 0 = Menunggu, 1 = Terverifikasi
  final String selectedDistrict;
  final bool isLoading;
  final String? error;

  const VerifikasiState({
    this.reports = const [],
    this.selectedFilterTab = 0,
    this.selectedDistrict = 'Semua Wilayah',
    this.isLoading = false,
    this.error,
  });

  List<LaporanWargaModel> get pendingReports =>
      reports.where((r) => !r.isVerified).toList();

  List<LaporanWargaModel> get verifiedReports =>
      reports.where((r) => r.isVerified).toList();

  List<LaporanWargaModel> get visibleReports {
    final byStatus = selectedFilterTab == 0 ? pendingReports : verifiedReports;
    if (selectedDistrict == 'Semua Wilayah') return byStatus;
    return byStatus
        .where((r) => r.district.toLowerCase() == selectedDistrict.toLowerCase())
        .toList();
  }

  VerifikasiState copyWith({
    List<LaporanWargaModel>? reports,
    int? selectedFilterTab,
    String? selectedDistrict,
    bool? isLoading,
    String? error,
  }) {
    return VerifikasiState(
      reports: reports ?? this.reports,
      selectedFilterTab: selectedFilterTab ?? this.selectedFilterTab,
      selectedDistrict: selectedDistrict ?? this.selectedDistrict,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class VerifikasiCubit extends Cubit<VerifikasiState> {
  final Api api;

  VerifikasiCubit({required this.api}) : super(const VerifikasiState());

  Future<void> loadReports() async {
    if (isClosed) return;
    emit(state.copyWith(isLoading: true, error: null));
    try {
      final res = await api.request('/early-warning/reports');
      final rawList = res['reports'] as List<dynamic>? ?? [];
      final parsed = rawList
          .map((e) {
            final item = e as Map<String, dynamic>;
            return LaporanWargaModel.fromJson({
              'id': item['id'], 'reporter_name': item['reporter_name'],
              'location': item['location'], 'district': item['region'],
              'water_level_cm': item['water_cm'], 'road_access': item['road_access'],
              'is_verified': item['status'] == 'Terverifikasi',
            });
          })
          .toList();
      if (isClosed) return;
      emit(state.copyWith(reports: parsed, isLoading: false));
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  void switchFilterTab(int index) =>
      emit(state.copyWith(selectedFilterTab: index));

  void selectDistrict(String district) =>
      emit(state.copyWith(selectedDistrict: district));

  Future<String?> submitReport({
    required String location,
    required String district,
    required int waterLevelCm,
    required String roadAccess,
    String? imageUrl,
  }) async {
    try {
      await api.request(
        '/verifikasi',
        body: {
          'location': location,
          'district': district,
          'water_level_cm': waterLevelCm,
          'road_access': roadAccess,
          if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
        },
      );
      await loadReports();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> verifyReport(String id) async {
    try {
      await api.request('/verifikasi/$id/verify', body: {});
      await loadReports();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> rejectReport(String id) async {
    try {
      await api.request('/verifikasi/$id', method: 'DELETE');
      await loadReports();
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
