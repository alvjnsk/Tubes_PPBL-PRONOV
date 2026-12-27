import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import '../assistance/lengkapi_profil_page.dart';

/// Data akun berasal dari sesi dan dimuat ulang dari /auth/me.
class ProfilePage extends StatefulWidget {
  final Api api;
  final Map<String, dynamic> user;
  const ProfilePage({super.key, required this.api, required this.user});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Map<String, dynamic> account;
  bool loading = false;
  String? error;

  @override
  void initState() {
    super.initState();
    account = Map<String, dynamic>.from(widget.user);
    refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.api.request('/auth/me');
      final data = result['user'];
      if (data is! Map) throw const FormatException('Respons profil tidak tersedia');
      if (mounted) setState(() => account = Map<String, dynamic>.from(data));
    } catch (_) {
      if (mounted) setState(() => error = 'Profil terbaru belum dapat dimuat. Data sesi ditampilkan.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String value(String key) {
    final text = account[key]?.toString().trim() ?? '';
    return text.isEmpty ? 'Belum tersedia' : text;
  }

  @override
  Widget build(BuildContext context) {
    final role = value('role');
    return Scaffold(
      appBar: AppBar(title: const Text('Profil akun'), actions: [
        IconButton(tooltip: 'Muat ulang profil', onPressed: loading ? null : refresh,
          icon: const Icon(Icons.refresh_rounded)),
      ]),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(padding: const EdgeInsets.all(20), children: [
          if (loading) const LinearProgressIndicator(),
          if (error != null) Padding(padding: const EdgeInsets.only(bottom: 12),
            child: Text(error!, style: TextStyle(color: context.palet.redup))),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              CircleAvatar(radius: 28, backgroundColor: context.palet.lembut,
                child: Icon(Icons.person_outline_rounded, color: context.palet.biru, size: 30)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value('name'), style: const TextStyle(color: Colors.white,
                  fontSize: 21, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(role.toUpperCase(), style: const TextStyle(color: Colors.white70)),
              ])),
            ]),
          ),
          const SizedBox(height: 24),
          Text('Informasi akun', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Container(decoration: BoxDecoration(color: context.palet.kartu,
            borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              _row(Icons.person_outline, 'Nama lengkap', value('name')),
              const Divider(height: 1),
              _row(Icons.alternate_email_rounded, 'Email', value('email')),
              const Divider(height: 1),
              _row(Icons.phone_outlined, 'Nomor telepon', value('phone')),
              const Divider(height: 1),
              _row(Icons.location_on_outlined, 'Wilayah', value('region')),
            ])),
          if (role == 'relawan') ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => LengkapiProfilPage(api: widget.api))),
              icon: const Icon(Icons.badge_outlined),
              label: const Text('Ubah profil keahlian relawan'),
            ),
          ],
        ]),
      ))),
    );
  }

  Widget _row(IconData icon, String label, String text) => ListTile(
    leading: Icon(icon, color: context.palet.biru), title: Text(label),
    subtitle: Text(text), contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
  );
}
