import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/home_shell.dart';
import '../../core/api.dart';
import '../assistance/lacak_status_page.dart';
import '../../core/theme.dart';
import '../command_center/cubit/verifikasi_cubit.dart';
import '../command_center/pages/pantau_page.dart';
import 'kirim_laporan_page.dart';

class CitizenHome extends StatefulWidget {
  final Api api;
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;

  const CitizenHome({super.key, required this.api, required this.user, required this.onLogout});

  @override
  State<CitizenHome> createState() => _CitizenHomeState();
}

class _CitizenHomeState extends State<CitizenHome> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final reports = context.watch<VerifikasiCubit>().state.reports;

    final pages = [
      PantauPage(user: widget.user, onLogout: widget.onLogout),
      Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Text(
            'Laporan Banjir Warga',
            style: TextStyle(fontWeight: FontWeight.w800, color: navy, fontSize: 18),
          ),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: () => context.read<VerifikasiCubit>().loadReports(),
              icon: const Icon(Icons.refresh_rounded, color: navy),
            ),
            IconButton(
              tooltip: 'Keluar',
              onPressed: () => widget.onLogout(),
              icon: const Icon(Icons.logout_rounded, color: navy),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: blue,
          foregroundColor: Colors.white,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => BlocProvider.value(
              value: context.read<VerifikasiCubit>(), child: const KirimLaporanPage())),
          ),
          icon: const Icon(Icons.add_alert_outlined),
          label: const Text('Lapor Banjir'),
        ),
        body: RefreshIndicator(
          onRefresh: () => context.read<VerifikasiCubit>().loadReports(),
          child: reports.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 120),
                    Center(
                      child: Text(
                        'Belum ada laporan banjir tercatat',
                        style: TextStyle(color: muted, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 84),
                  itemCount: reports.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final r = reports[i];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.location,
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Oleh ${r.reporterName} • Tinggi air ${r.waterLevelCm} cm (${r.roadAccess})',
                                  style: const TextStyle(color: muted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: r.isVerified ? const Color(0xFFDCFCE7) : pale,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              r.isVerified ? 'Terverifikasi' : 'Menunggu',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: r.isVerified ? const Color(0xFF15803D) : blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
      HomeShell(
        user: widget.user,
        onLogout: widget.onLogout,
        role: 'Warga',
        title: 'Portal warga',
        subtitle: 'Informasi wilayah dan kesiapsiagaan banjir dalam satu tempat.',
        hero: 'Pantau kondisi wilayah Anda',
        heroText: 'Pantau data demonstrasi dan ajukan laporan atau bantuan.',
        heroIcon: Icons.water_drop_outlined,
        accent: blue,
        menus: const [
          MenuPreview('Peta risiko', 'Informasi titik pantauan dan wilayah terdampak.', Icons.map_outlined),
          MenuPreview('Peringatan dini', 'Informasi status risiko dan riwayat peringatan.', Icons.notifications_active_outlined),
          MenuPreview('Lapor banjir', 'Kirim informasi kondisi di sekitar Anda.', Icons.edit_outlined),
          MenuPreview('Minta bantuan', 'Ajukan kebutuhan bantuan dan pantau status.', Icons.sos),
        ],
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      floatingActionButton: _tabIndex == 2
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => LacakStatusPage(api: widget.api))),
              icon: const Icon(Icons.sos),
              label: const Text('Minta Bantuan'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        backgroundColor: Colors.white,
        indicatorColor: pale,
        onDestinationSelected: (i) {
          setState(() => _tabIndex = i);
          if (i == 1) {
            context.read<VerifikasiCubit>().loadReports();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop, color: blue),
            label: 'Pantau',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign, color: blue),
            label: 'Lapor Banjir',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: blue),
            label: 'Portal',
          ),
        ],
      ),
    );
  }
}
