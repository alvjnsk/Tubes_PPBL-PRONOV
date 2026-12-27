import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/api.dart';
import '../../core/bilah_sinkron.dart';
import '../../core/cubit_data.dart';
import '../../core/theme.dart';
import 'cubits/profil_relawan_cubit.dart';
import 'tampilan_bantuan.dart';

/// Keahlian dan kecamatan relawan. Ditutup dengan nilai true setelah tersimpan.
class LengkapiProfilPage extends StatelessWidget {
  final Api api;
  const LengkapiProfilPage({super.key, required this.api});

  @override Widget build(BuildContext context) => BlocProvider(
    create: (_) => ProfilRelawanCubit(api)..muat(),
    child: const PantauKoneksi<ProfilRelawanCubit>(child: _FormProfil()),
  );
}

class _FormProfil extends StatefulWidget {
  const _FormProfil();
  @override State<_FormProfil> createState() => _FormProfilState();
}

class _FormProfilState extends State<_FormProfil> {
  final form = GlobalKey<FormState>();
  final kecamatan = TextEditingController();
  final keahlian = <String>{};
  bool keahlianKosong = false;

  @override void dispose() { kecamatan.dispose(); super.dispose(); }

  void isiForm(Map<String, dynamic> profil) {
    kecamatan.text = profil['kecamatan']?.toString() ?? '';
    keahlian..clear()..addAll([for (final k in (profil['keahlian'] as List? ?? const [])) if (kategoriBantuan.containsKey(k)) '$k']);
  }

  void simpan() {
    final valid = form.currentState!.validate();
    setState(() => keahlianKosong = keahlian.isEmpty);
    if (valid && keahlian.isNotEmpty) context.read<ProfilRelawanCubit>().simpan(keahlian.toList(), kecamatan.text.trim());
  }

  String? _kecamatan(String? v) { final t = (v ?? '').trim(); return t.isEmpty ? 'Kecamatan wajib diisi.' : t.length > 50 ? 'Kecamatan maksimal 50 karakter.' : null; }

  Widget isian(ProfilRelawanState state, bool busy) => Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    BilahSinkron(offline: state.offline, waktu: state.waktuSinkron),
    const InfoTile(Icons.volunteer_activism_outlined, 'Profil relawan', 'Dipakai untuk mencocokkan Anda dengan permintaan bantuan.'), const SizedBox(height: 18),
    if (state.error != null) Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: context.palet.galatLatar, borderRadius: BorderRadius.circular(9)), child: Text(state.error!, style: TextStyle(color: context.palet.galat, fontSize: 12))),
    const Text('Keahlian (pilih minimal satu)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)), const SizedBox(height: 7),
    Wrap(spacing: 8, runSpacing: 4, children: [for (final e in kategoriBantuan.entries) FilterChip(label: Text(e.value), selected: keahlian.contains(e.key), onSelected: busy ? null : (v) => setState(() { v ? keahlian.add(e.key) : keahlian.remove(e.key); if (keahlian.isNotEmpty) keahlianKosong = false; }))]),
    if (keahlianKosong) Padding(padding: EdgeInsets.only(top: 4), child: Text('Pilih minimal satu keahlian.', style: TextStyle(color: context.palet.galat, fontSize: 12))),
    const SizedBox(height: 15),
    Field(key: const Key('kecamatan'), label: 'Kecamatan', hint: 'Contoh: Buahbatu', icon: Icons.map_outlined, controller: kecamatan, validator: _kecamatan),
    FilledButton(onPressed: busy ? null : simpan, child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Simpan')),
  ]));

  @override Widget build(BuildContext context) => BlocConsumer<ProfilRelawanCubit, ProfilRelawanState>(
    listenWhen: (sebelum, s) => s.tersimpan || (sebelum.loading && s.profil != null),
    listener: (context, s) {
      if (!s.tersimpan) return isiForm(s.profil!);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil disimpan.')));
      Navigator.pop(context, true);
    },
    builder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Lengkapi Profil')),
    body: SafeArea(child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: state.loading
        ? const Center(child: CircularProgressIndicator())
        : state.errorMuat != null
            ? Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(state.errorMuat!, textAlign: TextAlign.center, style: TextStyle(color: context.palet.galat)), const SizedBox(height: 16), OutlinedButton(onPressed: context.read<ProfilRelawanCubit>().muat, child: const Text('Coba lagi'))]))
            : SingleChildScrollView(padding: const EdgeInsets.all(20), child: isian(state, state.busy || state.tersimpan))))),
  ));
}
