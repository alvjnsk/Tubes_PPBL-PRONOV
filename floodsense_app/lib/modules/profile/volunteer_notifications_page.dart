import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/theme.dart';

class VolunteerNotificationsPage extends StatefulWidget {
  final Api api;
  const VolunteerNotificationsPage({super.key, required this.api});
  @override
  State<VolunteerNotificationsPage> createState() => _VolunteerNotificationsPageState();
}

class _VolunteerNotificationsPageState extends State<VolunteerNotificationsPage> {
  List<Map<String, dynamic>> alerts = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); load(); }

  Future<void> load() async {
    if (mounted) setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.request('/relawan/peringatan');
      final data = result['alerts'];
      if (data is! List) throw const FormatException('Data tidak tersedia');
      final items = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      if (mounted) setState(() => alerts = items);
    } catch (_) {
      if (mounted) setState(() { alerts = []; error = 'Peringatan tidak dapat dimuat. Periksa koneksi dan coba lagi.'; });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> markRead(dynamic id) async {
    if (loading) return;
    setState(() => loading = true);
    try {
      await widget.api.request('/relawan/peringatan/$id/read', body: {});
      await load();
    } catch (_) {
      if (mounted) setState(() { loading = false; error = 'Peringatan belum berhasil ditandai dibaca.'; });
    }
  }

  bool yes(dynamic x) => x == true || x == 1 || x == '1';
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifikasi'), actions: [
      IconButton(tooltip: 'Muat ulang', onPressed: loading ? null : load,
        icon: const Icon(Icons.refresh)),
    ]),
    body: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 700),
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Text('Peringatan dini', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text('Peringatan untuk wilayah akun. Buka atau muat ulang untuk pembaruan.',
          style: TextStyle(color: context.palet.redup)),
        const SizedBox(height: 16),
        if (loading) const LinearProgressIndicator(),
        if (error != null) ...[
          Text(error!, style: TextStyle(color: context.palet.galat)),
          TextButton(onPressed: loading ? null : load, child: const Text('Coba lagi')),
        ] else if (!loading && alerts.isEmpty)
          const Text('Belum ada peringatan untuk wilayah akun.'),
        for (final alert in alerts) Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 4, children: [
              Pill('${alert['risk'] ?? 'Status belum tersedia'}'),
              Pill(yes(alert['active']) ? 'Aktif' : 'Historis'),
              if (yes(alert['simulation'])) const Pill('SIMULASI'),
              if (alert['read_at'] == null) const Pill('Belum dibaca'),
            ]),
            const SizedBox(height: 12),
            Text('${alert['message'] ?? 'Informasi peringatan tidak tersedia'}',
              style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('${alert['region'] ?? '—'} • ${alert['observed_at'] ?? '—'}'),
            Text('Sumber: ${alert['source'] ?? '—'}'),
            if (alert['read_at'] == null && alert['id'] != null)
              TextButton(onPressed: loading ? null : () => markRead(alert['id']),
                child: const Text('Tandai dibaca')),
          ]))),
      ]))),
  );
}
