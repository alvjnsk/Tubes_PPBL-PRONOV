import 'package:flutter/material.dart';
import '../../core/home_shell.dart';
class AdminHome extends StatelessWidget {
 final Map<String,dynamic> user;final Future<void> Function() onLogout;
 const AdminHome({super.key,required this.user,required this.onLogout});
 @override Widget build(BuildContext context)=>HomeShell(user:user,onLogout:onLogout,role:'Admin BPBD',title:'Command center',subtitle:'Pusat pemantauan dan koordinasi penanganan banjir.',hero:'Command Center BPBD',heroText:'Ruang kerja untuk pemantauan, validasi informasi, dan koordinasi penanganan.',heroIcon:Icons.dashboard_customize_outlined,accent:const Color(0xFF1D397E),menus:const [MenuPreview('Monitoring IoT','Pemantauan sensor dan titik banjir.',Icons.sensors),MenuPreview('Verifikasi laporan','Pemeriksaan laporan warga.',Icons.fact_check_outlined),MenuPreview('Manajemen kejadian','Prioritas kejadian dan penugasan petugas.',Icons.assignment_outlined),MenuPreview('Permintaan bantuan','Antrean permintaan dan prioritas SAW.',Icons.support_agent),MenuPreview('Manajemen relawan','Rekomendasi dan koordinasi relawan.',Icons.groups_outlined),MenuPreview('Laporan lapangan','Dokumentasi tindak lanjut.',Icons.description_outlined)]);
}
