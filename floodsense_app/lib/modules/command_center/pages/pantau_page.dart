import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme.dart';
import '../cubit/dashboard_cubit.dart';

class PantauPage extends StatelessWidget {
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;

  const PantauPage({
    super.key,
    required this.user,
    required this.onLogout,
  });

  static const List<String> _locations = [
    'Kab. Bandung, Bojongsoang',
    'Kab. Bandung, Dayeuhkolot',
    'Kab. Bandung, Baleendah',
    'Kab. Bandung, Rancaekek',
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final d = state.data;
        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: const Brand(compact: true),
            actions: [
              IconButton(
                tooltip: 'Muat ulang sensor',
                onPressed: () => context.read<DashboardCubit>().loadDashboard(),
                icon: const Icon(Icons.refresh_rounded, color: navy),
              ),
              IconButton(
                tooltip: 'Keluar',
                onPressed: () => onLogout(),
                icon: const Icon(Icons.logout_rounded, color: navy),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => context.read<DashboardCubit>().loadDashboard(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('DATA DEMO — bukan pembacaan sensor/CCTV aktual atau peringatan resmi.'),
                )),
                if (state.error != null)
                  Padding(padding: const EdgeInsets.all(12), child: Text('Data tidak tersedia: ${state.error}')),
                if (state.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: blue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          d.locationName,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (loc) => context.read<DashboardCubit>().loadDashboard(loc),
                        itemBuilder: (_) => _locations
                            .map((loc) => PopupMenuItem(value: loc, child: Text(loc)))
                            .toList(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: pale,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Ganti',
                            style: TextStyle(color: blue, fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (!state.isLoading && state.error == null) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [blue, navy]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.alertTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                          children: [
                            TextSpan(text: d.alertPrefix),
                            TextSpan(
                              text: d.alertHighlight,
                              style: const TextStyle(
                                color: Colors.amberAccent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(text: d.alertSuffix),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(d.lastUpdated, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _metricCard(
                        icon: Icons.water_outlined,
                        title: 'Tinggi Muka Air',
                        value: '${d.waterLevelCm} cm',
                        subtitle: '${d.reservoirName} • ${d.waterLevelStatus}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _metricCard(
                        icon: Icons.cloud_outlined,
                        title: 'Curah Hujan',
                        value: '${d.rainfallMm} mm',
                        subtitle: 'Intensitas: ${d.rainfallStatus}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.videocam_outlined, color: blue, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'CCTV: ${d.cctvLocation}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ),
                          Pill(d.cctvStreetLevel),
                        ],
                      ),
                      if (d.cctvImageUrl.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            d.cctvImageUrl,
                            height: 165,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              height: 110,
                              color: pale,
                              alignment: Alignment.center,
                              child: const Text('Ilustrasi CCTV tidak tersedia'),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (user['role'] == 'admin') FilledButton.icon(
                  onPressed: () async {
                    final msg = await context.read<DashboardCubit>().sendEarlyWarning();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                  },
                  icon: const Icon(Icons.campaign_outlined),
                  label: const Text('Simulasi Peringatan Dini Wilayah'),
                ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: pale,
            child: Icon(icon, color: blue, size: 19),
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: navy)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: muted, fontSize: 11)),
        ],
      ),
    );
  }
}
