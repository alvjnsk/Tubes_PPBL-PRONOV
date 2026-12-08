import 'package:flutter/material.dart';
import '../../core/home_shell.dart';
import '../../core/theme.dart';
class CitizenHome extends StatelessWidget {
 final Map<String,dynamic> user;final Future<void> Function() onLogout;
 const CitizenHome({super.key,required this.user,required this.onLogout});
 @override Widget build(BuildContext context)=>HomeShell(user:user,onLogout:onLogout,role:'Warga',title:'Portal warga',subtitle:'Informasi wilayah dan kesiapsiagaan banjir dalam satu tempat.',hero:'Pantau kondisi wilayah Anda',heroText:'Informasi risiko dan peringatan dini akan tersedia setelah modul pemantauan terhubung.',heroIcon:Icons.water_drop_outlined,accent:blue,menus:const [MenuPreview('Peta risiko','Informasi titik pantauan dan wilayah terdampak.',Icons.map_outlined),MenuPreview('Peringatan dini','Informasi status risiko dan riwayat peringatan.',Icons.notifications_active_outlined),MenuPreview('Lapor banjir','Kirim informasi kondisi di sekitar Anda.',Icons.edit_outlined),MenuPreview('Minta bantuan','Ajukan kebutuhan bantuan dan pantau status.',Icons.sos)]);
}
