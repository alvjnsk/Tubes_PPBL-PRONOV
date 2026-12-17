import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import 'tampilan_bantuan.dart';

/// Keahlian dan kecamatan relawan. Ditutup dengan nilai true setelah tersimpan.
class LengkapiProfilPage extends StatefulWidget {
  final Api api;
  const LengkapiProfilPage({super.key, required this.api});
  @override State<LengkapiProfilPage> createState() => _LengkapiProfilPageState();
}

class _LengkapiProfilPageState extends State<LengkapiProfilPage> {
  final form = GlobalKey<FormState>();
  final kecamatan = TextEditingController();
  final keahlian = <String>{};
  bool loading = true, busy = false, keahlianKosong = false;
  String? errorMuat, error;

  @override void initState() { super.initState(); muat(); }
  @override void dispose() { kecamatan.dispose(); super.dispose(); }

  Future<void> muat() async {
    setState(() { loading = true; errorMuat = null; });
    try {
      final data = (await widget.api.request('/relawan/profil'))['data'] as Map;
      if (!mounted) return;
      kecamatan.text = data['kecamatan']?.toString() ?? '';
      keahlian..clear()..addAll([for (final k in (data['keahlian'] as List? ?? const [])) if (kategoriBantuan.containsKey(k)) '$k']);
      setState(() => loading = false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { loading = false; errorMuat = e.message; });
    }
  }

  Future<void> simpan() async {
    final valid = form.currentState!.validate();
    setState(() => keahlianKosong = keahlian.isEmpty);
    if (!valid || keahlian.isEmpty) return;
    setState(() { busy = true; error = null; });
    try {
      await widget.api.put('/relawan/profil', {'keahlian': keahlian.toList(), 'kecamatan': kecamatan.text.trim()});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil disimpan.')));
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { busy = false; error = e.message; });
    }
  }

  String? _kecamatan(String? v) { final t = (v ?? '').trim(); return t.isEmpty ? 'Kecamatan wajib diisi.' : t.length > 50 ? 'Kecamatan maksimal 50 karakter.' : null; }

  Widget isian() => Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    const InfoTile(Icons.volunteer_activism_outlined, 'Profil relawan', 'Dipakai untuk mencocokkan Anda dengan permintaan bantuan.'), const SizedBox(height: 18),
    if (error != null) Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFE9E9), borderRadius: BorderRadius.circular(9)), child: Text(error!, style: const TextStyle(color: Color(0xFF9C2424), fontSize: 12))),
    const Text('Keahlian (pilih minimal satu)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12)), const SizedBox(height: 7),
    Wrap(spacing: 8, runSpacing: 4, children: [for (final e in kategoriBantuan.entries) FilterChip(label: Text(e.value), selected: keahlian.contains(e.key), onSelected: busy ? null : (v) => setState(() { v ? keahlian.add(e.key) : keahlian.remove(e.key); if (keahlian.isNotEmpty) keahlianKosong = false; }))]),
    if (keahlianKosong) const Padding(padding: EdgeInsets.only(top: 4), child: Text('Pilih minimal satu keahlian.', style: TextStyle(color: Color(0xFFB3261E), fontSize: 12))),
    const SizedBox(height: 15),
    Field(key: const Key('kecamatan'), label: 'Kecamatan', hint: 'Contoh: Buahbatu', icon: Icons.map_outlined, controller: kecamatan, validator: _kecamatan),
    FilledButton(onPressed: busy ? null : simpan, child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Simpan')),
  ]));

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lengkapi Profil'), backgroundColor: bg),
    body: SafeArea(child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: loading
        ? const Center(child: CircularProgressIndicator())
        : errorMuat != null
            ? Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(errorMuat!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF9C2424))), const SizedBox(height: 16), OutlinedButton(onPressed: muat, child: const Text('Coba lagi'))]))
            : SingleChildScrollView(padding: const EdgeInsets.all(20), child: isian())))),
  );
}
