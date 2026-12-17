import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/home_shell.dart';
import '../../core/api.dart';
import '../assistance/antrean_verifikasi_page.dart';
import '../../core/theme.dart';
import 'cubit/verifikasi_cubit.dart';
import 'pages/pantau_page.dart';
import 'pages/penanganan_page.dart';
import 'pages/verifikasi_page.dart';

class AdminHome extends StatefulWidget {
  final Api api;
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;

  const AdminHome({super.key, required this.api, required this.user, required this.onLogout});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pendingCount = context.watch<VerifikasiCubit>().state.pendingReports.length;

    final pages = [
      PantauPage(user: widget.user, onLogout: widget.onLogout),
      VerifikasiPage(onLogout: widget.onLogout),
      PenangananPage(onLogout: widget.onLogout),
      HomeShell(
        user: widget.user,
        onLogout: widget.onLogout,
        role: 'Admin BPBD',
        title: 'Command center',
        subtitle: 'Pusat pemantauan dan koordinasi penanganan banjir.',
        hero: 'Command Center BPBD',
        heroText: 'Ruang kerja untuk pemantauan, validasi informasi, dan koordinasi penanganan.',
        heroIcon: Icons.dashboard_customize_outlined,
        accent: const Color(0xFF1D397E),
        menus: const [
          MenuPreview('Monitoring IoT', 'Pemantauan sensor dan titik banjir.', Icons.sensors),
          MenuPreview('Verifikasi laporan', 'Pemeriksaan laporan warga.', Icons.fact_check_outlined),
          MenuPreview('Manajemen kejadian', 'Prioritas kejadian dan penugasan petugas.', Icons.assignment_outlined),
          MenuPreview('Permintaan bantuan', 'Antrean permintaan dan prioritas SAW.', Icons.support_agent),
          MenuPreview('Manajemen relawan', 'Rekomendasi dan koordinasi relawan.', Icons.groups_outlined),
          MenuPreview('Laporan lapangan', 'Dokumentasi tindak lanjut.', Icons.description_outlined),
        ],
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      floatingActionButton: _tabIndex == 3
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => AntreanVerifikasiPage(api: widget.api))),
              icon: const Icon(Icons.support_agent),
              label: const Text('Antrean Bantuan'),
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
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.sensors_outlined),
            selectedIcon: Icon(Icons.sensors, color: blue),
            label: 'Pantau',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.fact_check_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.fact_check, color: blue),
            ),
            label: 'Verifikasi',
          ),
          const NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment, color: blue),
            label: 'Penanganan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: blue),
            label: 'Portal',
          ),
        ],
      ),
    );
  }
}
