import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme.dart';
import '../cubit/penanganan_cubit.dart';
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
              style: TextStyle(fontWeight: FontWeight.w800, color: navy, fontSize: 18),
            ),
            actions: [
              IconButton(
                tooltip: 'Muat ulang',
                onPressed: () => context.read<PenangananCubit>().loadPenanganan(),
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
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: _statBox('${d.criticalPointsCount} Titik Kritis', d.criticalPointsSubtitle)),
                          const SizedBox(width: 10),
                          Expanded(child: _statBox('${d.fieldTeamsCount} Regu Aktif', d.fieldTeamsSubtitle)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Operasi Lapangan Aktif', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                if (d.activeItems.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: Text('Belum ada penugasan aktif', style: TextStyle(color: muted))),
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
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(color: Colors.white70, fontSize: 11)),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                child: Text(item.location, style: const TextStyle(color: muted, fontSize: 12)),
              ),
              Text('${item.progressPercent}%', style: const TextStyle(fontWeight: FontWeight.w800, color: blue)),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.title.replaceAll('\n', ' '), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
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
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: blue),
                ),
              ),
              const SizedBox(width: 8),
              Text('${item.teamName} • ${item.teamStatusNote}', style: const TextStyle(fontSize: 12, color: muted)),
            ],
          ),
        ],
      ),
    );
  }

  void _openAssignDialog(BuildContext context) {
    final locCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    String selectedTeam = 'Tim Charlie-3';
    bool isCritical = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Tugaskan Regu Lapangan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: locCtrl,
                decoration: const InputDecoration(hintText: 'Lokasi (mis. Dayeuhkolot RW 03)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(hintText: 'Jenis Tindakan (mis. Evakuasi Perahu Karet)'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: selectedTeam,
                items: const [
                  DropdownMenuItem(value: 'Tim Alfa-1', child: Text('Tim Alfa-1 (SAR)')),
                  DropdownMenuItem(value: 'Tim Bravo-2', child: Text('Tim Bravo-2 (Pompa)')),
                  DropdownMenuItem(value: 'Tim Charlie-3', child: Text('Tim Charlie-3 (Logistik)')),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => selectedTeam = v);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Prioritas Kritis', style: TextStyle(fontSize: 13)),
                value: isCritical,
                onChanged: (v) => setModalState(() => isCritical = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (locCtrl.text.trim().isEmpty || titleCtrl.text.trim().isEmpty) return;
                final code = selectedTeam.contains('Alfa')
                    ? 'A1'
                    : selectedTeam.contains('Bravo')
                        ? 'B2'
                        : 'C3';
                final err = await context.read<PenangananCubit>().assignTeam(
                      location: locCtrl.text.trim(),
                      title: titleCtrl.text.trim(),
                      teamCode: code,
                      teamName: selectedTeam,
                      isCritical: isCritical,
                    );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err ?? 'Tim berhasil ditugaskan')),
                );
              },
              child: const Text('Kirim Tugas'),
            ),
          ],
        ),
      ),
    );
  }
}