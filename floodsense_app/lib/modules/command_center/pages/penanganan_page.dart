import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme.dart';
import '../cubit/penanganan_cubit.dart';
import '../cubit/verifikasi_cubit.dart';
import '../models/penanganan_model.dart';

class PenangananPage extends StatelessWidget {
  final Future<void> Function() onLogout;

  const PenangananPage({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PenangananCubit, PenangananState>(
      builder: (context, state) {
        final d = state.data;
        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: const Text(
              'Penanganan Darurat',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: navy,
                fontSize: 18,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: () =>
                    context.read<PenangananCubit>().loadPenanganan(),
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
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: blue,
            foregroundColor: Colors.white,
            onPressed: () => _openAssignDialog(context),
            icon: const Icon(Icons.add_task_rounded),
            label: const Text('Tugaskan Tim'),
          ),
          body: RefreshIndicator(
            onRefresh: () => context.read<PenangananCubit>().loadPenanganan(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 84),
              children: [
                if (state.isLoading) const LinearProgressIndicator(),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [navy, blue]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.sectorName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _statBox(
                              '${d.criticalPointsCount} Titik Kritis',
                              d.criticalPointsSubtitle,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _statBox(
                              '${d.fieldTeamsCount} Regu Aktif',
                              d.fieldTeamsSubtitle,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Operasi Lapangan Aktif',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (d.activeItems.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'Belum ada penugasan aktif',
                        style: TextStyle(color: muted),
                      ),
                    ),
                  )
                else
                  ...d.activeItems.map((item) => _taskCard(item)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statBox(String title, String sub) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _taskCard(PenangananItemModel item) {
    final isCritical = item.statusLabel == 'KRITIS';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isCritical ? const Color(0xFFFEE2E2) : pale,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.statusLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isCritical ? const Color(0xFFDC2626) : blue,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.location,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
              Text(
                '${item.progressPercent}%',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.title.replaceAll('\n', ' '),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: item.progressPercent / 100.0,
            backgroundColor: pale,
            color: isCritical ? const Color(0xFFDC2626) : blue,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: pale,
                child: Text(
                  item.teamCode,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: blue,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${item.teamName} • ${item.teamStatusNote}',
                style: const TextStyle(fontSize: 12, color: muted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _openAssignDialog(BuildContext context) {
    // Ambil kedua Cubit dari context halaman sebelum masuk ke dialog (root Navigator)
    final verifikasiCubit = context.read<VerifikasiCubit>();
    final penangananCubit = context.read<PenangananCubit>();

    final titleCtrl = TextEditingController();
    String? selectedReportId;
    String selectedTeamName = penangananCubit.state.teams.first.name;
    bool isCritical = false;

    showDialog(
      context: context,
      builder: (ctx) => BlocBuilder<VerifikasiCubit, VerifikasiState>(
        bloc: verifikasiCubit,
        builder: (ctx, verState) {
          return BlocBuilder<PenangananCubit, PenangananState>(
            bloc: penangananCubit,
            builder: (ctx, penState) {
              final verifiedReports = verState.verifiedReports;
              final teams = penState.teams;

              if (verifiedReports.isNotEmpty &&
                  (selectedReportId == null ||
                      !verifiedReports.any((r) => r.id == selectedReportId))) {
                selectedReportId = verifiedReports.first.id;
              }

              if (teams.isNotEmpty &&
                  !teams.any((t) => t.name == selectedTeamName)) {
                selectedTeamName = teams.first.name;
              }

              return StatefulBuilder(
                builder: (ctx, setModalState) => AlertDialog(
                  title: const Text('Tugaskan Regu Lapangan'),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (verState.isLoading && verifiedReports.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (verState.error != null)
                          Text('Laporan gagal dimuat: ${verState.error}')
                        else if (verifiedReports.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Belum ada laporan warga yang terverifikasi. Verifikasi laporan terlebih dahulu di tab Verifikasi sebelum menugaskan tim.',
                              style: TextStyle(
                                color: Color(0xFF92400E),
                                fontSize: 12.5,
                                height: 1.4,
                              ),
                            ),
                          )
                        else
                          DropdownButtonFormField<String>(
                            key: ValueKey('report_$selectedReportId'),
                            initialValue: selectedReportId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Pilih Laporan Terverifikasi',
                            ),
                            items: verifiedReports.map((r) {
                              return DropdownMenuItem<String>(
                                value: r.id,
                                child: Text(
                                  '${r.location} (${r.district})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setModalState(() {
                                selectedReportId = v;
                              });
                            },
                          ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: titleCtrl,
                          decoration: const InputDecoration(
                            hintText:
                                'Jenis Tindakan (mis. Evakuasi Perahu Karet)',
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey(
                            'team_${selectedTeamName}_${teams.length}',
                          ),
                          initialValue: selectedTeamName,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Regu Lapangan',
                          ),
                          items: [
                            ...teams.map(
                              (t) => DropdownMenuItem<String>(
                                value: t.name,
                                child: Text(
                                  t.displayLabel,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const DropdownMenuItem<String>(
                              value: '__ADD_NEW_TEAM__',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.add_circle_outline_rounded,
                                    size: 18,
                                    color: blue,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Tambah Tim Baru...',
                                    style: TextStyle(
                                      color: blue,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          onChanged: (v) async {
                            if (v == null) return;
                            if (v == '__ADD_NEW_TEAM__') {
                              final createdName = await _openAddTeamDialog(
                                ctx,
                                penangananCubit,
                              );
                              if (createdName != null && ctx.mounted) {
                                setModalState(
                                  () => selectedTeamName = createdName,
                                );
                              }
                              return;
                            }
                            setModalState(() => selectedTeamName = v);
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Prioritas Kritis (pilih manual)',
                            style: TextStyle(fontSize: 13),
                          ),
                          value: isCritical,
                          onChanged: (v) => setModalState(() => isCritical = v),
                        ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Batal'),
                    ),
                    FilledButton(
                      onPressed: verifiedReports.isEmpty
                          ? null
                          : () async {
                              if (selectedReportId == null ||
                                  titleCtrl.text.trim().isEmpty) {
                                return;
                              }
                              final report = verifiedReports.firstWhere(
                                (r) => r.id == selectedReportId,
                              );
                              final team = teams.firstWhere(
                                (t) => t.name == selectedTeamName,
                                orElse: () => teams.first,
                              );
                              final locationLabel =
                                  report.location.toLowerCase().contains(
                                    report.district.toLowerCase(),
                                  )
                                  ? report.location
                                  : '${report.location}, ${report.district}';

                              final err = await penangananCubit.assignTeam(
                                laporanId: report.id,
                                location: locationLabel,
                                title: titleCtrl.text.trim(),
                                teamCode: team.code,
                                teamName: team.name,
                                isCritical: isCritical,
                              );
                              if (!ctx.mounted) return;
                              if (err == null) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      err ?? 'Tim berhasil ditugaskan',
                                    ),
                                  ),
                                );
                              }
                            },
                      child: const Text('Kirim Tugas'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<String?> _openAddTeamDialog(
    BuildContext context,
    PenangananCubit penangananCubit,
  ) async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final roleCtrl = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Regu Lapangan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                hintText: 'Nama Tim (mis. Tim Delta-4)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: codeCtrl,
              maxLength: 4,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                hintText: 'Kode Regu (mis. D4)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: roleCtrl,
              decoration: const InputDecoration(
                hintText: 'Bidang Tugas (mis. Medis & Evakuasi)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              if (newName.isEmpty) return;
              await penangananCubit.addTeam(
                name: newName,
                code: codeCtrl.text.trim(),
                role: roleCtrl.text.trim(),
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx, newName);
            },
            child: const Text('Simpan Tim'),
          ),
        ],
      ),
    );
  }
}
