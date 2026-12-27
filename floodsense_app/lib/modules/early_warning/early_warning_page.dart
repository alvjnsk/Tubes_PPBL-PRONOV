import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/api.dart';
import '../profile/profile_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'data/early_warning_cache.dart' show Data;
import 'state/early_warning_state.dart';
import 'state/calista_theme.dart';
import 'widgets/early_warning_banner.dart';
import 'widgets/report_form.dart';
import 'widgets/report_form_dialog.dart';

const _prefix = '/early-warning';
List<Data> _list(dynamic x) =>
    (x as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
String _text(dynamic x, [String fallback = '—']) => x?.toString() ?? fallback;
bool _yes(dynamic x) => x == true || x == 1 || x == '1';
double _num(dynamic x) => double.tryParse('$x') ?? 0;

class EarlyWarningPage extends StatelessWidget {
  final Api api;
  final Data user;
  final Future<void> Function() onLogout;
  final bool admin;
  final VoidCallback? onOpenMonitoring, onOpenAssistance, onOpenResponse;
  const EarlyWarningPage({
    super.key,
    required this.api,
    required this.user,
    required this.onLogout,
    this.admin = false,
    this.onOpenMonitoring,
    this.onOpenAssistance,
    this.onOpenResponse,
  });
  @override
  Widget build(BuildContext context) => CalistaThemeScope(
    child: BlocProvider<EarlyWarningCubit>(
      key: ValueKey('${user['id']}:${user['role']}'),
      create: (_) =>
          EarlyWarningCubit(api: api, user: user, admin: admin)..start(),
      child: _EarlyWarningView(
        api: api,
        user: user,
        onLogout: onLogout,
        admin: admin,
        onOpenMonitoring: onOpenMonitoring,
        onOpenAssistance: onOpenAssistance,
        onOpenResponse: onOpenResponse,
      ),
    ),
  );
}

class _EarlyWarningView extends StatefulWidget {
  final Api api;
  final Data user;
  final Future<void> Function() onLogout;
  final bool admin;
  final VoidCallback? onOpenMonitoring, onOpenAssistance, onOpenResponse;
  const _EarlyWarningView({
    required this.api,
    required this.user,
    required this.onLogout,
    required this.admin,
    this.onOpenMonitoring,
    this.onOpenAssistance,
    this.onOpenResponse,
  });
  @override
  State<_EarlyWarningView> createState() => _EarlyWarningViewState();
}

class _EarlyWarningViewState extends State<_EarlyWarningView> {
  EarlyWarningCubit get controller => context.read<EarlyWarningCubit>();
  EarlyWarningSnapshot get state => controller.state;
  int get tab => state.tab;
  String get region => state.region;
  String? get error => state.error;
  bool get loading => state.loading;
  List<Data> get points => state.points;
  List<Data> get alerts => state.alerts;
  List<Data> get reports => state.reports;
  List<String> get regions => state.regions;
  String get reportFilter => state.reportFilter;
  bool get dark => Theme.of(context).brightness == Brightness.dark;
  Color get navy => Theme.of(context).colorScheme.onSurface;
  Color get muted => Theme.of(context).colorScheme.onSurfaceVariant;
  Color get blue => Theme.of(context).colorScheme.primary;
  Color _risk(dynamic x) => switch (x) {
    'Aman' => Color(dark ? 0xFF81D8A7 : 0xFF17764F),
    'Siaga' => Color(dark ? 0xFFFFCF82 : 0xFF9A6208),
    'Bahaya' => Color(dark ? 0xFFFFA4AC : 0xFFB8303B),
    _ => muted,
  };
  List<String> get titles => widget.admin
      ? [
          'Ringkasan',
          'Peta pantauan',
          'Peringatan',
          'Verifikasi laporan',
          'Kelola data',
        ]
      : [
          'Beranda',
          'Peta risiko',
          'Peringatan',
          'Laporan saya',
          'Lapor banjir',
        ];
  List<IconData> get icons => [
    Icons.home_outlined,
    Icons.map_outlined,
    Icons.notifications_outlined,
    widget.admin ? Icons.fact_check_outlined : Icons.history,
    widget.admin ? Icons.settings_outlined : Icons.add_circle_outline,
  ];
  Widget serviceShortcuts() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      if (widget.onOpenMonitoring != null)
        OutlinedButton.icon(
          onPressed: widget.onOpenMonitoring,
          icon: const Icon(Icons.sensors),
          label: const Text('Pemantauan'),
        ),
      if (widget.onOpenResponse != null)
        OutlinedButton.icon(
          onPressed: widget.onOpenResponse,
          icon: const Icon(Icons.assignment_outlined),
          label: const Text('Penanganan'),
        ),
      if (widget.onOpenAssistance != null)
        OutlinedButton.icon(
          onPressed: widget.onOpenAssistance,
          icon: const Icon(Icons.support_agent),
          label: Text(widget.admin ? 'Antrean bantuan' : 'Minta bantuan'),
        ),
    ],
  );
  Future<void> load({bool silent = false}) => controller.load(silent: silent);
  List<Data> get filtered => points
      .where((p) => region == 'Semua wilayah' || p['region'] == region)
      .toList();
  List<Data> get filteredAlerts => alerts
      .where((p) => region == 'Semua wilayah' || p['region'] == region)
      .toList();
  void toast(String text) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> post(String path, Data data) async {
    await controller.post(path, data);
  }

  Widget heading(String a, String b) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        a,
        style: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w800,
          color: navy,
        ),
      ),
      const SizedBox(height: 5),
      Text(b, style: TextStyle(color: muted)),
    ],
  );
  Widget panel(Widget child) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );
  Widget tag(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withAlpha(22),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
    ),
  );
  Widget pointCard(Data p) {
    final r = Map<String, dynamic>.from(p['reading'] as Map? ?? {});
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 5,
            children: [
              tag(_text(p['risk'], _text(p['data_status'])), _risk(p['risk'])),
              if (_yes(r['simulation'])) tag('SIMULASI', muted),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _text(p['name']),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(_text(p['region'])),
          const Divider(),
          Text(
            'Ketinggian air: ${_text(r['water_cm'])} cm   •   Curah hujan: ${_text(r['rain_mm'])} mm',
          ),
          Text('Kualitas: ${_text(p['data_status'])}'),
          Text('Sumber: ${_text(r['source'])}'),
          Text('Waktu pengamatan (server): ${_text(r['observed_at'])}'),
          if (r['reason'] != null) Text('Catatan: ${r['reason']}'),
          if (r['model'] != null) Text('Model: ${r['model']}'),
          const SizedBox(height: 8),
          Text(
            _text(p['description'], 'Belum ada uraian.'),
            style: TextStyle(color: muted),
          ),
          Text(
            'Panduan: ${_text(p['guidance'], 'Ikuti informasi resmi petugas setempat.')}',
          ),
          if (widget.admin && error == null)
            TextButton.icon(
              onPressed: () => editPoint(p),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Ubah informasi'),
            ),
        ],
      ),
    );
  }

  Widget stat(String label, int count, Color color, IconData icon) => Card(
    elevation: 0,
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 8),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(label, style: TextStyle(color: muted, fontSize: 12)),
        ],
      ),
    ),
  );
  Widget adaptiveGrid(List<Widget> children, {double minWidth = 150}) =>
      LayoutBuilder(
        builder: (context, c) {
          final count = (c.maxWidth / minWidth).floor().clamp(1, 4).toInt();
          final width = (c.maxWidth - (count - 1) * 12) / count;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: children
                .map((w) => SizedBox(width: width, child: w))
                .toList(),
          );
        },
      );
  Widget shortcut(int i, String title, String subtitle, IconData icon) => Card(
    elevation: 0,
    margin: EdgeInsets.zero,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => controller.selectTab(i),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: blue),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(subtitle, style: TextStyle(color: muted, fontSize: 12)),
          ],
        ),
      ),
    ),
  );
  Widget dashboard() => LayoutBuilder(
    builder: (context, c) {
      final split = c.maxWidth >= 760;
      final pending = reports.where((r) => r['status'] == 'Menunggu').length;
      final current = filtered.where((p) => p['risk'] != null).length;
      final stats = widget.admin
          ? [
              stat('Titik pantauan', filtered.length, blue, Icons.sensors),
              stat(
                'Data terkini',
                current,
                _risk('Aman'),
                Icons.check_circle_outline,
              ),
              stat(
                'Bahaya',
                filtered.where((p) => p['risk'] == 'Bahaya').length,
                _risk('Bahaya'),
                Icons.warning_amber_rounded,
              ),
              if (error == null)
                stat(
                  'Laporan menunggu',
                  pending,
                  _risk('Siaga'),
                  Icons.fact_check_outlined,
                ),
            ]
          : [
              for (final status in [
                'Aman',
                'Siaga',
                'Bahaya',
                'Tidak tersedia',
              ])
                stat(
                  status,
                  filtered
                      .where(
                        (p) => status == 'Tidak tersedia'
                            ? p['risk'] == null
                            : p['risk'] == status,
                      )
                      .length,
                  _risk(status),
                  Icons.location_on_outlined,
                ),
            ];
      final mapPanel = panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading(
              'Peta pantauan',
              error != null
                  ? 'Titik historis. Peta dasar memerlukan internet.'
                  : 'Titik berwarna berdasarkan klasifikasi.',
            ),
            const SizedBox(height: 12),
            mapCanvas(split ? 340 : 240),
            TextButton.icon(
              onPressed: () => controller.selectTab(1),
              icon: const Icon(Icons.open_in_full),
              label: const Text('Buka peta lengkap'),
            ),
          ],
        ),
      );
      final summary = panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading(
              widget.admin ? 'Antrean verifikasi' : 'Peringatan terbaru',
              widget.admin
                  ? 'Laporan menunggu pemeriksaan'
                  : 'Informasi wilayah yang dipilih',
            ),
            const SizedBox(height: 8),
            if (error != null)
              const Text(
                'Status laporan dan peringatan tidak tersedia saat offline.',
              )
            else if (widget.admin) ...[
              if (pending == 0) const Text('Tidak ada laporan menunggu.'),
              for (final r
                  in reports.where((r) => r['status'] == 'Menunggu').take(4))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_text(r['location'])),
                  subtitle: Text(_text(r['region'])),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => reportDetail(r['id']),
                ),
            ] else ...[
              if (filteredAlerts.isEmpty) const Text('Belum ada peringatan.'),
              for (final a in filteredAlerts.take(3))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          tag(_text(a['risk']), _risk(a['risk'])),
                          tag(_yes(a['active']) ? 'Aktif' : 'Historis', muted),
                        ],
                      ),
                      Text(
                        _text(a['message']),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _text(a['observed_at']),
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
            ],
            TextButton(
              onPressed: () => controller.selectTab(widget.admin ? 3 : 2),
              child: Text(
                widget.admin ? 'Lihat semua laporan' : 'Lihat semua peringatan',
              ),
            ),
          ],
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(split ? 28 : 20),
            decoration: BoxDecoration(
              color: const Color(0xFF142451),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.admin ? 'Admin BPBD' : 'Warga',
                  style: const TextStyle(
                    color: Color(0xFFCCD5FF),
                    letterSpacing: 1,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.admin
                      ? 'Pusat informasi dan peringatan dini'
                      : 'Halo, ${widget.user['name'] ?? 'Pengguna'}!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: split ? 30 : 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.admin
                      ? 'Pantau kualitas data, klasifikasi risiko, dan verifikasi laporan warga.'
                      : 'Pantau risiko banjir dan sampaikan kondisi di sekitarmu.',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Prototipe akademik • Bukan peringatan resmi',
                  style: TextStyle(color: Color(0xFFCCD5FF), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          EarlyWarningBanner(
            points: filtered,
            region: region,
            unavailable: error != null,
            onDetails: () => controller.selectTab(2),
          ),
          const SizedBox(height: 12),
          if (filtered.any((p) => _yes((p['reading'] as Map?)?['simulation'])))
            Text(
              'Memuat data SIMULASI. Jangan digunakan untuk keputusan darurat.',
              style: TextStyle(color: muted, fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: 12),
          adaptiveGrid(stats, minWidth: split ? 175 : 142),
          const SizedBox(height: 20),
          heading('Akses cepat', 'Pilih layanan sesuai peran akun.'),
          const SizedBox(height: 12),
          adaptiveGrid(
            widget.admin
                ? [
                    shortcut(
                      3,
                      'Verifikasi laporan',
                      error == null ? '$pending menunggu' : 'Butuh koneksi',
                      Icons.fact_check_outlined,
                    ),
                    shortcut(
                      4,
                      'Kelola data',
                      'Titik, informasi dan input simulasi',
                      Icons.sensors,
                    ),
                    shortcut(
                      2,
                      'Peringatan',
                      'Riwayat perubahan risiko',
                      Icons.notifications_outlined,
                    ),
                  ]
                : [
                    shortcut(
                      4,
                      'Lapor banjir',
                      'Kirim informasi kejadian',
                      Icons.add_a_photo_outlined,
                    ),
                    shortcut(
                      3,
                      'Laporan saya',
                      'Pantau status verifikasi',
                      Icons.history,
                    ),
                    shortcut(
                      2,
                      'Peringatan',
                      'Baca informasi terbaru',
                      Icons.notifications_outlined,
                    ),
                    shortcut(
                      1,
                      'Peta risiko',
                      'Lihat kondisi wilayah',
                      Icons.map_outlined,
                    ),
                  ],
            minWidth: split ? 180 : 142,
          ),
          const SizedBox(height: 18),
          if (MediaQuery.sizeOf(context).width < 850) serviceShortcuts(),
          const SizedBox(height: 20),
          if (split)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: mapPanel),
                const SizedBox(width: 12),
                Expanded(flex: 2, child: summary),
              ],
            )
          else ...[
            mapPanel,
            summary,
          ],
          heading(
            'Kondisi wilayah',
            'Data, sumber dan waktu pembaruan per titik.',
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            panel(const Text('Belum ada titik pantauan untuk wilayah ini.')),
          if (split)
            adaptiveGrid(filtered.map(pointCard).toList(), minWidth: 350)
          else
            ...filtered.map(pointCard),
        ],
      );
    },
  );
  Widget mapCanvas(double height) => SizedBox(
    height: height,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: FlutterMap(
        key: ValueKey('$region-${filtered.map((p) => p['id']).join(',')}'),
        options: MapOptions(
          initialCenter: filtered.isEmpty
              ? const LatLng(-6.9175, 107.6191)
              : LatLng(
                  _num(filtered.first['lat']),
                  _num(filtered.first['lng']),
                ),
          initialZoom: 12,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.floodsense.app',
          ),
          MarkerLayer(
            markers: [
              for (final p in filtered)
                Marker(
                  point: LatLng(_num(p['lat']), _num(p['lng'])),
                  width: 46,
                  height: 46,
                  child: IconButton(
                    tooltip: _text(p['name']),
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: Text(_text(p['name'])),
                        content: SingleChildScrollView(child: pointCard(p)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    ),
                    icon: Icon(
                      Icons.location_on,
                      color: _risk(p['risk']),
                      size: 36,
                    ),
                  ),
                ),
            ],
          ),
          RichAttributionWidget(
            attributions: [
              TextSourceAttribution('© OpenStreetMap contributors'),
            ],
          ),
        ],
      ),
    ),
  );
  Widget mapPage() => LayoutBuilder(
    builder: (context, c) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        heading(
          'Peta titik pantauan',
          error != null
              ? 'Titik historis saja. Peta dasar memerlukan internet.'
              : 'Warna marker menunjukkan hasil klasifikasi, bukan jaminan keamanan.',
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final t in ['Aman', 'Siaga', 'Bahaya', 'Tidak tersedia'])
              tag(t, _risk(t)),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.any((p) => _yes((p['reading'] as Map?)?['simulation'])))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Peta memuat titik dengan pembacaan simulasi.',
              style: TextStyle(color: muted),
            ),
          ),
        mapCanvas(c.maxWidth >= 760 ? 480 : 320),
        const SizedBox(height: 12),
        if (filtered.isEmpty) panel(const Text('Belum ada titik pantauan.')),
        if (c.maxWidth >= 760)
          adaptiveGrid(filtered.map(pointCard).toList(), minWidth: 350)
        else
          ...filtered.map(pointCard),
      ],
    ),
  );
  Widget alertPage() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading(
        'Notifikasi & peringatan dini',
        'Diperbarui saat aplikasi terbuka. Pilih wilayah untuk melihat riwayat peringatan.',
      ),
      const SizedBox(height: 12),
      if (filteredAlerts.isEmpty) panel(const Text('Belum ada peringatan.')),
      ...filteredAlerts.map(
        (a) => panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  tag(_text(a['risk']), _risk(a['risk'])),
                  tag(_yes(a['active']) ? 'Aktif' : 'Historis', muted),
                  if (_yes(a['personal'])) tag('Wilayah Anda', blue),
                  if (_yes(a['simulation'])) tag('SIMULASI', muted),
                  if (a['read_at'] == null) tag('Belum dibaca', blue),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                _text(a['message']),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text('${a['region']} • ${a['observed_at']}'),
              Text('Sumber: ${a['source']}'),
              if (a['read_at'] == null)
                TextButton(
                  onPressed: () async {
                    try {
                      await post('/alerts/${a['id']}/read', {});
                    } catch (e) {
                      toast('$e');
                    }
                  },
                  child: const Text('Tandai dibaca'),
                ),
            ],
          ),
        ),
      ),
    ],
  );
  Widget reportList() => LayoutBuilder(
    builder: (context, c) {
      final rows = reports
          .where((r) => reportFilter == 'Semua' || r['status'] == reportFilter)
          .toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            widget.admin ? 'Verifikasi laporan warga' : 'Riwayat laporan',
            widget.admin
                ? 'Periksa bukti dan catat keputusan.'
                : 'Laporan hanya dapat dilihat oleh kamu dan admin BPBD.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in [
                'Semua',
                'Menunggu',
                'Terverifikasi',
                'Perlu Perbaikan',
                'Ditolak',
              ])
                ChoiceChip(
                  label: Text(
                    '$status (${reports.where((r) => status == 'Semua' || r['status'] == status).length})',
                  ),
                  selected: reportFilter == status,
                  onSelected: (_) => controller.filterReports(status),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            panel(const Text('Tidak ada laporan pada filter ini.'))
          else if (c.maxWidth >= 760)
            panel(
              SizedBox(
                width: double.infinity,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 22,
                    columns: const [
                      DataColumn(label: Text('Nomor')),
                      DataColumn(label: Text('Wilayah')),
                      DataColumn(label: Text('Lokasi')),
                      DataColumn(label: Text('Tinggi air')),
                      DataColumn(label: Text('Akses jalan')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Tindakan')),
                    ],
                    rows: [
                      for (final r in rows)
                        DataRow(
                          cells: [
                            DataCell(Text('#${r['id']}')),
                            DataCell(Text(_text(r['region']))),
                            DataCell(
                              SizedBox(
                                width: 170,
                                child: Text(
                                  _text(r['location']),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            DataCell(Text('${_text(r['water_cm'])} cm')),
                            DataCell(Text(_text(r['road_access']))),
                            DataCell(
                              tag(
                                _text(r['status']),
                                r['status'] == 'Terverifikasi'
                                    ? _risk('Aman')
                                    : r['status'] == 'Ditolak'
                                    ? _risk('Bahaya')
                                    : _risk('Siaga'),
                              ),
                            ),
                            DataCell(
                              TextButton(
                                onPressed: () => reportDetail(r['id']),
                                child: Text(
                                  widget.admin ? 'Periksa' : 'Detail',
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            )
          else
            ...rows.map(
              (r) => panel(
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '#${r['id']} • ${r['location']}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${r['region']} • ${r['status']}\n${r['water_cm'] ?? '—'} cm • ${r['road_access'] ?? '—'}\n${r['observed_at']}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => reportDetail(r['id']),
                ),
              ),
            ),
        ],
      );
    },
  );
  Future<void> reportDetail(dynamic id) async {
    try {
      final result = await widget.api.request('$_prefix/reports/$id');
      if (!mounted) return;
      final r = Map<String, dynamic>.from(result['report'] as Map);
      final history = _list(result['history']);
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Laporan #$id'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tag(_text(r['status']), blue),
                  Text('${r['region']} • ${r['location']}'),
                  if (widget.admin)
                    Text('Pelapor: ${_text(r['reporter_name'])}'),
                  Text('Waktu: ${r['observed_at']}'),
                  Text('Tinggi air: ${_text(r['water_cm'])} cm'),
                  Text('Akses jalan: ${_text(r['road_access'])}'),
                  Text('Koordinat: ${_text(r['lat'])}, ${_text(r['lng'])}'),
                  const Divider(),
                  Text(_text(r['description'])),
                  if (r['photo'] != null)
                    Image.memory(
                      base64Decode(r['photo'] as String),
                      height: 220,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Text('Foto tidak dapat dibuka'),
                    ),
                  const Divider(),
                  Text(
                    'Catatan: ${_text(r['review_note'], 'Belum diperiksa')}',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Riwayat perubahan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ...history.map(
                    (h) => Text('${h['created_at']} — ${h['event']}'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Tutup'),
            ),
            if (widget.admin && r['status'] == 'Menunggu')
              TextButton(
                onPressed: () {
                  Navigator.pop(c);
                  reviewReport(id);
                },
                child: const Text('Verifikasi'),
              ),
          ],
        ),
      );
    } catch (e) {
      toast('$e');
    }
  }

  Future<void> reviewReport(dynamic id) async {
    final data = await formDialog(
      context,
      'Keputusan verifikasi',
      [const FieldSpec('review_note', 'Catatan / alasan', lines: 3)],
      choice: const ['Terverifikasi', 'Perlu Perbaikan', 'Ditolak'],
      choiceKey: 'status',
    );
    if (data == null || !mounted) return;
    try {
      await post('/reports/$id/review', data);
      toast('Keputusan tersimpan');
    } catch (e) {
      toast('$e');
    }
  }

  Future<void> editPoint(Data p) async {
    final d = await formDialog(context, 'Kelola informasi', [
      FieldSpec(
        'description',
        'Uraian informasi',
        lines: 3,
        initial: _text(p['description'], ''),
      ),
      FieldSpec(
        'guidance',
        'Panduan tindakan',
        lines: 3,
        initial: _text(p['guidance'], ''),
      ),
    ]);
    if (d == null || !mounted) return;
    try {
      await post('/points/${p['id']}/info', d);
      toast('Informasi tersimpan');
    } catch (e) {
      toast('$e');
    }
  }

  Widget adminData() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading(
        'Kelola data pemantauan',
        'Input demonstrasi; data sensor asli dapat dikirim melalui API admin dengan kontrak yang sama.',
      ),
      const SizedBox(height: 12),
      panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Titik pemantauan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () async {
                final d = await formDialog(context, 'Tambah titik', const [
                  FieldSpec('region', 'Wilayah', initial: 'Braga'),
                  FieldSpec('name', 'Nama titik', initial: 'Titik demo'),
                  FieldSpec('lat', 'Latitude', initial: '-6.9175'),
                  FieldSpec('lng', 'Longitude', initial: '107.6191'),
                ]);
                if (d == null || !mounted) return;
                try {
                  await post('/points', d);
                  toast('Titik tersimpan');
                } catch (e) {
                  toast('$e');
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah titik'),
            ),
            const SizedBox(height: 10),
            ...points.map(
              (p) => ListTile(
                title: Text(_text(p['name'])),
                subtitle: Text(_text(p['region'])),
                trailing: TextButton(
                  onPressed: () => reading(p),
                  child: const Text('Input data uji'),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
  Future<void> reading(Data p) async {
    final d = await formDialog(context, 'Data pemantauan simulasi', const [
      FieldSpec('water_cm', 'Ketinggian air (cm)', initial: '80'),
      FieldSpec('rain_mm', 'Curah hujan (mm)', initial: '30'),
      FieldSpec('source', 'Sumber', initial: 'Simulasi admin'),
    ]);
    if (d == null || !mounted) return;
    try {
      final result = await controller.post('/readings', {
        ...d,
        'point_id': p['id'],
        'simulation': true,
        'observed_at': DateTime.now()
            .toUtc()
            .subtract(const Duration(seconds: 2))
            .toIso8601String(),
      });
      toast('Hasil: ${_text(result['risk'], _text(result['reason']))}');
    } catch (e) {
      toast('$e');
    }
  }

  Widget page() {
    if (error != null && tab >= 2)
      return panel(const Text('Data server tidak tersedia. Sambungkan kembali untuk membaca peringatan, melihat laporan, atau mengirim perubahan.',),);
    return switch (tab) {
      0 => dashboard(),
      1 => mapPage(),
      2 => alertPage(),
      3 => reportList(),
      _ =>
        widget.admin
            ? adminData()
            : ReportForm(
                api: widget.api,
                regions: regions,
                initialRegion: _text(widget.user['region'], ''),
                onSent: () async {
                  if (!mounted) return;
                  final controller = this.controller;
                  controller.selectTab(3);
                  await controller.reloadAfterWrite();
                },
              ),
    };
  }

  @override
  Widget build(BuildContext context) {
    context.watch<EarlyWarningCubit>();
    final unread = alerts
        .where((a) => _yes(a['personal']) && a['read_at'] == null)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          MediaQuery.sizeOf(context).width < 420 ? 'FS' : 'FloodSense',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          const CalistaThemeToggle(),
          IconButton(
            tooltip: error != null
                ? 'Notifikasi peringatan tidak tersedia'
                : 'Notifikasi: $unread belum dibaca di wilayah akun',
            onPressed: () => controller.openPersonalAlerts(),
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Profil akun',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ProfilePage(api: widget.api, user: widget.user),
            )),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => load(),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => widget.onLogout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (c, b) {
          final wide = b.maxWidth >= 850;
          return Row(
            children: [
              if (wide)
                SizedBox(
                  width: 230,
                  child: Material(
                    color: Theme.of(context).colorScheme.surface,
                    child: ListView(
                      padding: const EdgeInsets.all(12),
                      children: [
                        Text(
                          widget.admin ? 'ADMIN BPBD' : 'PORTAL WARGA',
                          style: TextStyle(
                            color: muted,
                            fontSize: 12,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (var i = 0; i < titles.length; i++)
                          ListTile(
                            selected: tab == i,
                            selectedTileColor: Theme.of(
                              context,
                            ).colorScheme.secondaryContainer,
                            leading: Icon(icons[i]),
                            title: Text(titles[i]),
                            onTap: () => controller.selectTab(i),
                          ),
                        const Divider(height: 28),
                        if (widget.onOpenMonitoring != null)
                          ListTile(leading: const Icon(Icons.sensors),
                            title: const Text('Pemantauan'),
                            onTap: widget.onOpenMonitoring),
                        if (widget.onOpenResponse != null)
                          ListTile(leading: const Icon(Icons.assignment_outlined),
                            title: const Text('Penanganan'),
                            onTap: widget.onOpenResponse),
                        if (widget.onOpenAssistance != null)
                          ListTile(leading: const Icon(Icons.support_agent),
                            title: Text(widget.admin ? 'Antrean bantuan' : 'Minta bantuan'),
                            onTap: widget.onOpenAssistance),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  children: [
                    if (tab < 3)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value:
                              regions.contains(region) ||
                                  region == 'Semua wilayah'
                              ? region
                              : 'Semua wilayah',
                          items:
                              [
                                    'Semua wilayah',
                                    ...regions.where(
                                      (x) => x != 'Semua wilayah',
                                    ),
                                  ]
                                  .map(
                                    (x) => DropdownMenuItem(
                                      value: x,
                                      child: Text(x),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (x) =>
                              controller.selectRegion(x ?? 'Semua wilayah'),
                        ),
                      ),
                    if (error != null)
                      MaterialBanner(
                        content: Text(
                          state.cached
                              ? 'Offline • cache lokal tersimpan ${state.savedAt?.toLocal().toString().split('.')[0] ?? "—"}. Bukan kondisi terkini. $error'
                              : 'Data server tidak tersedia: $error',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => load(),
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    Expanded(
                      child: loading && points.isEmpty
                          ? const Center(child: CircularProgressIndicator())
                          : SingleChildScrollView(
                              key: PageStorageKey(tab),
                              padding: EdgeInsets.all(wide ? 24 : 16),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1050,
                                  ),
                                  child: page(),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: MediaQuery.sizeOf(context).width >= 850
          ? null
          : NavigationBar(
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              selectedIndex: tab,
              onDestinationSelected: (i) => controller.selectTab(i),
              destinations: [
                for (var i = 0; i < titles.length; i++)
                  NavigationDestination(
                    icon: Icon(icons[i]),
                    label: i == 1
                        ? 'Peta'
                        : i == 2
                        ? 'Peringatan'
                        : i == 3
                        ? (widget.admin ? 'Verifikasi' : 'Riwayat')
                        : i == 4
                        ? (widget.admin ? 'Kelola' : 'Lapor')
                        : 'Beranda',
                  ),
              ],
            ),
    );
  }
}
