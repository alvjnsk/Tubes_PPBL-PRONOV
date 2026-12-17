import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme.dart';
import '../cubit/verifikasi_cubit.dart';
import '../models/verifikasi_model.dart';

class VerifikasiPage extends StatelessWidget {
  final Future<void> Function() onLogout;

  const VerifikasiPage({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VerifikasiCubit, VerifikasiState>(
      builder: (context, state) {
        final visibleList = state.visibleReports;
        final pendingCount = state.pendingReports.length;
        final verifiedCount = state.verifiedReports.length;
        final districts = [
          'Semua Wilayah',
          'Bojongsoang',
          'Baleendah',
          'Dayeuhkolot',
          'Rancaekek',
        ];

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: const Text(
              'Verifikasi Laporan',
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
                onPressed: () => onLogout(),
                icon: const Icon(Icons.logout_rounded, color: navy),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: pale,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _tabBtn(
                            label: 'Menunggu ($pendingCount)',
                            selected: state.selectedFilterTab == 0,
                            onTap: () => context.read<VerifikasiCubit>().switchFilterTab(0),
                          ),
                          _tabBtn(
                            label: 'Terverifikasi ($verifiedCount)',
                            selected: state.selectedFilterTab == 1,
                            onTap: () => context.read<VerifikasiCubit>().switchFilterTab(1),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      onSelected: (v) => context.read<VerifikasiCubit>().selectDistrict(v),
                      itemBuilder: (_) => districts
                          .map((d) => PopupMenuItem(value: d, child: Text(d)))
                          .toList(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              state.selectedDistrict == 'Semua Wilayah'
                                  ? 'Semua'
                                  : state.selectedDistrict,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const Icon(Icons.keyboard_arrow_down_rounded, size: 17),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (state.isLoading) const LinearProgressIndicator(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => context.read<VerifikasiCubit>().loadReports(),
                  child: visibleList.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 120),
                            Center(
                              child: Text(
                                state.error ??
                                    (state.selectedFilterTab == 0
                                        ? 'Tidak ada laporan menunggu verifikasi'
                                        : 'Belum ada laporan terverifikasi'),
                                style: const TextStyle(color: muted, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: visibleList.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final r = visibleList[index];
                            return _reportCard(context, r);
                          },
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tabBtn({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? blue : muted,
          ),
        ),
      ),
    );
  }

  Widget _reportCard(BuildContext context, LaporanWargaModel report) {
    final waterColor = switch (report.severity) {
      WaterSeverity.critical => const Color(0xFFDC2626),
      WaterSeverity.warning => blue,
      WaterSeverity.normal => navy,
    };

    return Container(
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
              CircleAvatar(
                radius: 19,
                backgroundColor: pale,
                child: Text(
                  report.initials,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: blue),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${report.reporterName} • ${report.timeAgo}',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      report.location,
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Tinggi Air', style: TextStyle(fontSize: 11.5, color: muted)),
                      const SizedBox(height: 3),
                      Text(
                        '${report.waterLevelCm} cm',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: waterColor),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Akses Jalan', style: TextStyle(fontSize: 11.5, color: muted)),
                      const SizedBox(height: 3),
                      Text(
                        report.roadAccess,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: report.isRoadBlocked ? const Color(0xFFDC2626) : navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (report.imageUrl != null && report.imageUrl!.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                report.imageUrl!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 90,
                  color: pale,
                  alignment: Alignment.center,
                  child: const Text(
                    'Foto Bukti Lapangan',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (!report.isVerified)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final err = await context.read<VerifikasiCubit>().verifyReport(report.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            err == null
                                ? 'Laporan ${report.reporterName} terverifikasi & tersimpan di database'
                                : 'Gagal verifikasi: $err',
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                    label: const Text('Verifikasi'),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () async {
                    final err = await context.read<VerifikasiCubit>().rejectReport(report.id);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          err == null
                              ? 'Laporan ${report.reporterName} ditolak'
                              : 'Gagal menolak: $err',
                        ),
                      ),
                    );
                  },
                  child: const Text('Tolak'),
                ),
              ],
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_rounded, size: 17, color: Color(0xFF15803D)),
                  SizedBox(width: 6),
                  Text(
                    'Laporan Terverifikasi',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}