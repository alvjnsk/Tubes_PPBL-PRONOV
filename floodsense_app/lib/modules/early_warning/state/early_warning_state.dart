import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api.dart';
import '../data/early_warning_cache.dart';

List<Data> asDataList(dynamic value) => (value as List? ?? [])
    .map((e) => Map<String, dynamic>.from(e as Map))
    .toList();

class EarlyWarningSnapshot {
  final int tab;
  final String region, reportFilter;
  final List<Data> points, alerts, reports;
  final List<String> regions;
  final bool loading, cached;
  final String? error;
  final DateTime? savedAt;
  EarlyWarningSnapshot({
    this.tab = 0,
    this.region = 'Semua wilayah',
    this.reportFilter = 'Semua',
    List<Data> points = const [],
    List<Data> alerts = const [],
    List<Data> reports = const [],
    List<String> regions = const [],
    this.loading = true,
    this.cached = false,
    this.error,
    this.savedAt,
  }) : points = List.unmodifiable(
         points.map((p) => Map<String, dynamic>.unmodifiable(p)),
       ),
       alerts = List.unmodifiable(
         alerts.map((p) => Map<String, dynamic>.unmodifiable(p)),
       ),
       reports = List.unmodifiable(
         reports.map((p) => Map<String, dynamic>.unmodifiable(p)),
       ),
       regions = List.unmodifiable(regions);
}

class EarlyWarningCubit extends Cubit<EarlyWarningSnapshot> {
  final Api api;
  final Data user;
  final bool admin;
  final EarlyWarningCache cache;
  EarlyWarningCubit({
    required this.api,
    required this.user,
    required this.admin,
    EarlyWarningCache? storage,
  }) : cache = storage ?? EarlyWarningCache(user),
       super(EarlyWarningSnapshot()) {
    if (!admin && (user['region'] ?? '').toString().isNotEmpty) {
      region = user['region'].toString();
    }
  }

  static const allRegions = 'Semua wilayah';
  String get regionKey =>
      'floodsense.ew.region.${Api.base}.${user['role']}.${user['id']}';
  String region = allRegions;
  String reportFilter = 'Semua';
  int tab = 0;
  List<Data> points = [], alerts = [], reports = [];
  List<String> regions = [];
  bool loading = true, cached = false, _disposed = false;
  String? error;
  DateTime? savedAt;
  Timer? _timer;
  Future<void>? _inFlight;
  Future<void> _preferenceWrite = Future.value();

  void _emit() {
    if (!_disposed && !isClosed) {
      emit(
        EarlyWarningSnapshot(
          tab: tab,
          region: region,
          reportFilter: reportFilter,
          points: points,
          alerts: alerts,
          reports: reports,
          regions: regions,
          loading: loading,
          cached: cached,
          error: error,
          savedAt: savedAt,
        ),
      );
    }
  }

  Future<void> start() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!_disposed) region = p.getString(regionKey) ?? region;
    } catch (_) {}
    if (_disposed) return;
    await load();
    if (!_disposed) {
      _timer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => load(silent: true),
      );
    }
  }

  void selectTab(int i) {
    tab = i;
    _emit();
  }

  void filterReports(String value) {
    reportFilter = value;
    _emit();
  }

  Future<void> selectRegion(String value) {
    region = value;
    _emit();
    return _preferenceWrite = _preferenceWrite.then((_) => _saveRegion(value));
  }

  Future<void> _saveRegion(String value) async {
    try {
      await (await SharedPreferences.getInstance()).setString(regionKey, value);
    } catch (_) {}
  }

  void openPersonalAlerts() {
    unawaited(
      selectRegion(
        regions.contains(user['region'])
            ? user['region'].toString()
            : allRegions,
      ),
    );
    selectTab(2);
  }

  Future<void> load({bool silent = false}) {
    if (_disposed) return Future.value();
    return _inFlight ??= _load(silent).whenComplete(() {
      _inFlight = null;
    });
  }

  Future<void> _load(bool silent) async {
    if (!silent) {
      loading = true;
      _emit();
    }
    try {
      final results = await Future.wait([
        api.request('/early-warning/points'),
        api.request('/early-warning/alerts'),
        api.request('/early-warning/reports'),
        api.request('/regions'),
      ]);
      if (_disposed) return;
      points = asDataList(results[0]['points']);
      alerts = asDataList(results[1]['alerts']);
      reports = asDataList(results[2]['reports']);
      regions = {
        ...(results[3]['regions'] as List? ?? []).map((x) => '$x'),
        ...points.map((p) => '${p['region']}'),
      }.toList();
      if (!regions.contains(region)) region = allRegions;
      error = null;
      cached = false;
      savedAt = null;
      try {
        await cache.save(points, regions);
      } catch (_) {}
    } catch (e) {
      if (_disposed) return;
      error = e.toString();
      // Never display old private reports or notifications as current.
      points = [];
      alerts = [];
      reports = [];
      cached = false;
      savedAt = null;
      // Only connection/server failures may fall back to historical points.
      // Authorization/validation errors must not reveal a cached response.
      if (e is ApiException && (e.status == 0 || e.status >= 500)) {
        try {
          final data = await cache.read();
          if (_disposed) return;
          if (data != null) {
            points = asDataList(data['points'])
                .map(
                  (p) => {
                    ...p,
                    'risk': null,
                    'data_status': 'Cache lokal (bukan terkini)',
                  },
                )
                .toList();
            regions = List<String>.from(data['regions'] as List? ?? []);
            if (!regions.contains(region)) region = allRegions;
            savedAt = DateTime.tryParse(data['saved_at'].toString());
            cached = true;
          }
        } catch (_) {}
      }
    } finally {
      if (!_disposed) {
        loading = false;
        _emit();
      }
    }
  }

  Future<void> reloadAfterWrite() async {
    final pending = _inFlight;
    if (pending != null) await pending;
    await load(silent: true);
  }

  Future<Data> post(String path, Data data) async {
    final result = await api.request('/early-warning$path', body: data);
    await reloadAfterWrite();
    return result;
  }

  @override
  Future<void> close() {
    _disposed = true;
    _timer?.cancel();
    return super.close();
  }
}
