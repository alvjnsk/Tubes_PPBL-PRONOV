import 'package:flutter/material.dart';

/// Current monitoring state, not an official emergency alert. No cached or
/// historical reading is promoted to a current warning.
class EarlyWarningBanner extends StatelessWidget {
  final List<Map<String, dynamic>> points;
  final String region;
  final bool unavailable;
  final VoidCallback onDetails;
  const EarlyWarningBanner({super.key, required this.points,
    required this.region, required this.unavailable, required this.onDetails});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dangerColor = Color(dark ? 0xFFFFA4AC : 0xFFB8303B);
    final cautionColor = Color(dark ? 0xFFFFCF82 : 0xFF9A6208);
    final safeColor = Color(dark ? 0xFF81D8A7 : 0xFF17764F);
    final current = unavailable ? <Map<String, dynamic>>[] : points.where(
      (p) => p['data_status'] == 'Terkini' &&
        ['Aman', 'Siaga', 'Bahaya'].contains(p['risk'])).toList();
    final danger = current.where((p) => p['risk'] == 'Bahaya').toList();
    final caution = current.where((p) => p['risk'] == 'Siaga').toList();
    final flagged = [...danger, ...caution];
    final unknown = points.length - current.length;
    final String title;
    final String description;
    final Color color;
    final IconData icon;
    if (danger.isNotEmpty) {
      title = 'PERINGATAN BANJIR • BAHAYA';
      color = dangerColor;
      icon = Icons.warning_rounded;
      description = '${danger.length} titik berstatus Bahaya, ${caution.length} titik Siaga.';
    } else if (caution.isNotEmpty) {
      title = 'PERINGATAN BANJIR • SIAGA';
      color = cautionColor;
      icon = Icons.warning_amber_rounded;
      description = '${caution.length} titik berstatus Siaga.';
    } else if (current.isEmpty) {
      title = 'STATUS RISIKO BELUM TERSEDIA';
      color = Theme.of(context).colorScheme.onSurfaceVariant;
      icon = Icons.info_outline;
      description = unavailable ? 'Koneksi gagal. Kondisi terkini tidak dapat dipastikan.' :
        'Belum ada data pemantauan terkini yang layak.';
    } else {
      title = 'HASIL PEMANTAUAN • AMAN';
      color = safeColor;
      icon = Icons.info_outline;
      description = '${current.length} titik berstatus Aman menurut model. Bukan jaminan bebas banjir.';
    }
    return Semantics(liveRegion: true, child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color.withAlpha(17),
        borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withAlpha(95))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 28), const SizedBox(width: 10),
          Expanded(child: Text(title, style: TextStyle(color: color, fontSize: 17,
            fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 8), Text('Wilayah: $region'), Text(description),
        if (unknown > 0) Text('$unknown titik belum memiliki data terkini yang layak.'),
        for (final p in flagged.take(3)) ...[
          const SizedBox(height: 8),
          Text('${p['name']} • ${p['region']} • ${p['risk']}',
            style: TextStyle(color: p['risk']=='Bahaya'?dangerColor:cautionColor,
              fontWeight: FontWeight.bold)),
          if (p['reading'] is Map) ...[
            Text('Air: ${p['reading']['water_cm'] ?? "—"} cm • ${p['reading']['observed_at'] ?? "—"}'),
            Text('Sumber: ${p['reading']['source'] ?? "—"}'),
            if ([true,1,'1'].contains(p['reading']['simulation']))
              const Text('SIMULASI — bukan kondisi aktual.', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
          Text('Panduan: ${p['guidance'] ?? "Ikuti informasi resmi petugas setempat."}'),
        ],
        if (flagged.length > 3) Text('${flagged.length - 3} titik lainnya tersedia di peta.'),
        if (current.any((p) => p['reading'] is Map && [true,1,'1'].contains(p['reading']['simulation'])))
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('Memuat data simulasi. Tidak untuk keputusan darurat.')),
        const SizedBox(height: 8),
        TextButton.icon(onPressed: onDetails, icon: const Icon(Icons.notifications_outlined),
          label: const Text('Lihat detail dan riwayat peringatan')),
      ]),
    ));
  }
}
