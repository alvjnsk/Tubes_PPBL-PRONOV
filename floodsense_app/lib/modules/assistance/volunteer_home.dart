import 'package:flutter/material.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import '../../core/theme_cubit.dart';
import '../profile/profile_page.dart';
import '../profile/volunteer_notifications_page.dart';
import 'tugas_relawan_page.dart';

class VolunteerHome extends StatelessWidget {
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;
  final Api api;
  const VolunteerHome({super.key, required this.user, required this.onLogout, required this.api});

  @override
  Widget build(BuildContext context) {
    void openTasks() => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TugasRelawanPage(api: api)));
    void openProfile() => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProfilePage(api: api, user: user)));
    return Scaffold(
      appBar: AppBar(title: const Brand(compact: true), actions: [
        const TombolTema(),
        IconButton(tooltip: 'Notifikasi', onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => VolunteerNotificationsPage(api: api))),
          icon: const Icon(Icons.notifications_outlined)),
        IconButton(tooltip: 'Profil akun', onPressed: openProfile,
          icon: const Icon(Icons.account_circle_outlined)),
        IconButton(tooltip: 'Keluar', onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded)),
      ]),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const SizedBox(height: 8),
          Text('Halo, ${user['name'] ?? 'Relawan'}',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: context.palet.tinta, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('Pantau penugasan dan perbarui kesiapan bantuan.',
            style: TextStyle(color: context.palet.redup)),
          const SizedBox(height: 24),
          Container(padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(20)),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.volunteer_activism_outlined, color: Colors.white, size: 30),
              SizedBox(height: 16),
              Text('Koordinasi relawan', style: TextStyle(color: Colors.white,
                fontSize: 20, fontWeight: FontWeight.w800)),
              SizedBox(height: 8),
              Text('Lihat tugas dan kelola ketersediaan serta lokasi Anda.',
                style: TextStyle(color: Colors.white70, height: 1.4)),
            ])),
          const SizedBox(height: 24),
          Text('Layanan', style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: context.palet.tinta, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Card(child: ListTile(contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(backgroundColor: context.palet.lembut,
              child: Icon(Icons.assignment_ind_outlined, color: context.palet.biru)),
            title: const Text('Tugas Relawan', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Lihat penugasan, lokasi, dan ketersediaan'),
            trailing: const Icon(Icons.chevron_right), onTap: openTasks)),
          const SizedBox(height: 10),
          Card(child: ListTile(contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(backgroundColor: context.palet.lembut,
              child: Icon(Icons.person_outline_rounded, color: context.palet.biru)),
            title: const Text('Profil saya', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Lihat akun dan kelola keahlian relawan'),
            trailing: const Icon(Icons.chevron_right), onTap: openProfile)),
        ]),
      ))),
    );
  }
}
