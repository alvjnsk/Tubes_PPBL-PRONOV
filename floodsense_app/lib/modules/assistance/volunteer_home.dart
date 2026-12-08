import 'package:flutter/material.dart';
import '../../core/home_shell.dart';
class VolunteerHome extends StatelessWidget {
 final Map<String,dynamic> user;final Future<void> Function() onLogout;
 const VolunteerHome({super.key,required this.user,required this.onLogout});
 @override Widget build(BuildContext context)=>HomeShell(user:user,onLogout:onLogout,role:'Relawan',title:'Portal relawan',subtitle:'Ruang kerja koordinasi bantuan dan tugas lapangan.',hero:'Siap membantu masyarakat',heroText:'Penawaran tugas, lokasi bantuan, dan pembaruan penanganan akan terhubung di sini.',heroIcon:Icons.volunteer_activism_outlined,accent:const Color(0xFF157A78),menus:const [MenuPreview('Tugas bantuan','Lihat penawaran tugas dan instruksi.',Icons.assignment_ind_outlined),MenuPreview('Ketersediaan','Atur kesiapan dan kategori bantuan.',Icons.event_available_outlined),MenuPreview('Tracking bantuan','Perbarui perkembangan penanganan.',Icons.route_outlined),MenuPreview('Laporan lapangan','Kirim dokumentasi hasil penanganan.',Icons.camera_alt_outlined)]);
}
