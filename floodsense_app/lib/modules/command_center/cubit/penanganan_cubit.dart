import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api.dart';
import '../models/penanganan_model.dart';

class FieldTeamModel {
  final String code;
  final String name;
  final String role;

  const FieldTeamModel({
    required this.code,
    required this.name,
    required this.role,
  });

  String get displayLabel => role.trim().isNotEmpty ? '$name ($role)' : name;

  Map<String, dynamic> toJson() => {
        'code': code,
        'name': name,
        'role': role,
      };

  factory FieldTeamModel.fromJson(Map<String, dynamic> json) {
    return FieldTeamModel(
      code: json['code']?.toString() ?? 'TM',
      name: json['name']?.toString() ?? 'Tim Lapangan',
      role: json['role']?.toString() ?? 'Umum',
    );
  }
}

const List<FieldTeamModel> defaultFieldTeams = [
  FieldTeamModel(code: 'A1', name: 'Tim Alfa-1', role: 'SAR'),
  FieldTeamModel(code: 'B2', name: 'Tim Bravo-2', role: 'Pompa'),
  FieldTeamModel(code: 'C3', name: 'Tim Charlie-3', role: 'Logistik'),
];

class PenangananState {
  final PenangananDashboardModel data;
  final List<FieldTeamModel> teams;
  final bool isLoading;
  final String? error;

  const PenangananState({
    required this.data,
    this.teams = defaultFieldTeams,
    this.isLoading = false,
    this.error,
  });

  PenangananState copyWith({
    PenangananDashboardModel? data,
    List<FieldTeamModel>? teams,
    bool? isLoading,
    String? error,
  }) {
    return PenangananState(
      data: data ?? this.data,
      teams: teams ?? this.teams,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PenangananCubit extends Cubit<PenangananState> {
  static const String _teamsPrefsKey = 'floodsense_field_teams';
  final Api api;

  PenangananCubit({required this.api})
      : super(PenangananState(data: PenangananDashboardModel.initial())) {
    _loadSavedTeams();
  }

  Future<void> _loadSavedTeams() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_teamsPrefsKey);
      if (rawJson != null && rawJson.isNotEmpty) {
        final decoded = jsonDecode(rawJson) as List<dynamic>;
        final loaded = decoded
            .map((e) => FieldTeamModel.fromJson(e as Map<String, dynamic>))
            .toList();
        if (loaded.isNotEmpty) {
          emit(state.copyWith(teams: loaded));
        }
      }
    } catch (_) {
      // Tetap gunakan daftar tim default apabila penyimpanan lokal belum terisi
    }
  }

  Future<void> addTeam({
    required String name,
    required String code,
    required String role,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;

    final cleanCode = code.trim().isNotEmpty
        ? code.trim().toUpperCase()
        : _generateCodeFromName(cleanName, state.teams.length + 1);
    final cleanRole = role.trim().isNotEmpty ? role.trim() : 'Umum';

    final exists = state.teams.any(
      (t) => t.name.toLowerCase() == cleanName.toLowerCase(),
    );
    if (exists) return;

    final updated = [
      ...state.teams,
      FieldTeamModel(code: cleanCode, name: cleanName, role: cleanRole),
    ];
    emit(state.copyWith(teams: updated));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _teamsPrefsKey,
      jsonEncode(updated.map((t) => t.toJson()).toList()),
    );
  }

  String _generateCodeFromName(String name, int fallbackNumber) {
    final words = name
        .replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && w.toLowerCase() != 'tim')
        .toList();
    if (words.isNotEmpty) {
      final firstChar = words.first[0].toUpperCase();
      final digitMatch = RegExp(r'\d+').firstMatch(name);
      final suffix = digitMatch?.group(0) ?? fallbackNumber.toString();
      return '$firstChar$suffix';
    }
    return 'T$fallbackNumber';
  }

  Future<void> loadPenanganan() async {
    emit(state.copyWith(isLoading: true, error: null));
    await _loadSavedTeams();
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
    required String laporanId,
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
          'laporan_id': laporanId,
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
