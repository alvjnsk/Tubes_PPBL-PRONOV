import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme.dart';
import '../command_center/cubit/verifikasi_cubit.dart';

class KirimLaporanPage extends StatefulWidget {
  const KirimLaporanPage({super.key});

  @override
  State<KirimLaporanPage> createState() => _KirimLaporanPageState();
}

class _KirimLaporanPageState extends State<KirimLaporanPage> {
  final _formKey = GlobalKey<FormState>();
  final _locationCtrl = TextEditingController();
  final _waterCtrl = TextEditingController();
  final _imageCtrl = TextEditingController();

  String _district = 'Bojongsoang';
  String _roadAccess = 'Terputus';
  bool _submitting = false;

  @override
  void dispose() {
    _locationCtrl.dispose();
    _waterCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() => _submitting = true);

    final err = await context.read<VerifikasiCubit>().submitReport(
          location: _locationCtrl.text.trim(),
          district: _district,
          waterLevelCm: int.parse(_waterCtrl.text.trim()),
          roadAccess: _roadAccess,
          imageUrl: _imageCtrl.text.trim(),
        );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (err == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan banjir berhasil dikirim untuk diverifikasi Admin')),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim laporan: $err')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Lapor Kondisi Banjir',
          style: TextStyle(fontWeight: FontWeight.w800, color: navy, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Wilayah Kecamatan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                const SizedBox(height: 7),
                DropdownButtonFormField<String>(
                  initialValue: _district,
                  items: const ['Bojongsoang', 'Dayeuhkolot', 'Baleendah', 'Rancaekek']
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _district = v);
                  },
                ),
                const SizedBox(height: 15),
                Field(
                  label: 'Alamat / Titik Lokasi',
                  hint: 'cth. Jl. Sukabirus, Bojongsoang',
                  icon: Icons.location_on_outlined,
                  controller: _locationCtrl,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                Field(
                  label: 'Perkiraan Tinggi Air (cm)',
                  hint: 'cth. 65',
                  icon: Icons.water_drop_outlined,
                  controller: _waterCtrl,
                  keyboard: TextInputType.number,
                  validator: (v) {
                    final val = int.tryParse(v?.trim() ?? '');
                    if (val == null || val <= 0) return 'Masukkan tinggi air dalam cm';
                    return null;
                  },
                ),
                const Text('Kondisi Akses Jalan', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
                const SizedBox(height: 7),
                DropdownButtonFormField<String>(
                  initialValue: _roadAccess,
                  items: const ['Terputus', 'Roda 2 Tinggi', 'Bisa Roda 4']
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _roadAccess = v);
                  },
                ),
                const SizedBox(height: 15),
                Field(
                  label: 'URL Foto Bukti (Opsional)',
                  hint: 'https://...',
                  icon: Icons.image_outlined,
                  controller: _imageCtrl,
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: const Icon(Icons.send_rounded),
                  label: Text(_submitting ? 'Mengirim...' : 'Kirim Laporan Banjir'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}