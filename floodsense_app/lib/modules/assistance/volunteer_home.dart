import 'package:flutter/material.dart';
import '../../core/home_shell.dart';
import '../../core/api.dart';
import 'tugas_relawan_page.dart';
class VolunteerHome extends StatelessWidget {
 final Map<String,dynamic> user;final Future<void> Function() onLogout;final Api api;
 const VolunteerHome({super.key,required this.user,required this.onLogout,required this.api});
 @override Widget build(BuildContext context)=>Scaffold(body:HomeShell(user:user,onLogout:onLogout,role:'Relawan',title:'Portal relawan',subtitle:'Ruang kerja koordinasi bantuan dan tugas lapangan.',hero:'Siap membantu masyarakat',heroText:'Penawaran tugas, lokasi bantuan, dan pembaruan penanganan akan terhubung di sini.',heroIcon:Icons.volunteer_activism_outlined,accent:const Color(0xFF157A78),menus:const [MenuPreview('Tugas bantuan','Lihat penawaran tugas dan instruksi.',Icons.assignment_ind_outlined),MenuPreview('Ketersediaan','Atur kesiapan dan kategori bantuan.',Icons.event_available_outlined),MenuPreview('Tracking bantuan','Perbarui perkembangan penanganan.',Icons.route_outlined),MenuPreview('Laporan lapangan','Kirim dokumentasi hasil penanganan.',Icons.camera_alt_outlined)]),floatingActionButton:FloatingActionButton.extended(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>TugasRelawanPage(api:api))),icon:const Icon(Icons.assignment_ind_outlined),label:const Text('Tugas Relawan')));
}
