import 'package:flutter/material.dart';
const blue = Color(0xFF1B5685);
const navy = Color(0xFF102E46);
const bg = Color(0xFFF4F7FA);
const pale = Color(0xFFE6F1F5);
const muted = Color(0xFF526776);
/// Warna yang ikut tema. Pakai lewat context.palet.
class Palet {
  final Color latar, kartu, lembut, lembutTua, isian, petunjuk, tinta, redup, biru, tombol, galat, galatLatar, sukses, suksesLatar, peringatanLatar;
  const Palet({required this.latar, required this.kartu, required this.lembut, required this.lembutTua, required this.isian, required this.petunjuk, required this.tinta, required this.redup, required this.biru, required this.tombol, required this.galat, required this.galatLatar, required this.sukses, required this.suksesLatar, required this.peringatanLatar});

  static const terang = Palet(
    latar: bg, kartu: Colors.white, lembut: pale, lembutTua: Color(0xFFD2E9EC), isian: Color(0xFFF0F5F7), petunjuk: Color(0xFF81919D),
    tinta: navy, redup: muted, biru: blue, tombol: blue, galat: Color(0xFF9C2424), galatLatar: Color(0xFFFFE9E9),
    sukses: Color(0xFF1E6B34), suksesLatar: Color(0xFFE6F4EA), peringatanLatar: Color(0xFFFFF4DB),
  );
  static const gelap = Palet(
    latar: Color(0xFF0F1424), kartu: Color(0xFF1A2138), lembut: Color(0xFF28314F), lembutTua: Color(0xFF364169), isian: Color(0xFF232B47), petunjuk: Color(0xFF8D93B0),
    tinta: Color(0xFFE6E9F7), redup: Color(0xFFA9AEC6), biru: Color(0xFFA5B1F7), tombol: Color(0xFF4A5FDB), galat: Color(0xFFFFB4AB), galatLatar: Color(0xFF4A2024),
    sukses: Color(0xFF9BDDAE), suksesLatar: Color(0xFF1B3B28), peringatanLatar: Color(0xFF43371A),
  );
}

extension PaletTema on BuildContext {
  bool get modeGelap => Theme.of(this).brightness == Brightness.dark;
  Palet get palet => modeGelap ? Palet.gelap : Palet.terang;

  /// Warna khas peran diterangkan di mode gelap agar ikon tetap terbaca.
  Color aksen(Color warna) => modeGelap ? Color.lerp(warna, Colors.white, .6)! : warna;
}

ThemeData floodTheme([Brightness brightness = Brightness.light]) {
  final gelap = brightness == Brightness.dark;
  final p = gelap ? Palet.gelap : Palet.terang;
  return ThemeData(
    useMaterial3: true, scaffoldBackgroundColor: p.latar, fontFamily: 'Inter', dividerColor: gelap ? p.lembutTua : const Color(0xFFDCE6EB),
    colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: brightness, primary: p.biru, surface: p.kartu, onSurface: gelap ? p.tinta : null, onSurfaceVariant: gelap ? p.redup : null),
    appBarTheme: AppBarTheme(backgroundColor: p.kartu, foregroundColor: p.tinta, elevation: 0, centerTitle: false),
    cardTheme: gelap ? CardThemeData(color: p.kartu) : null,
    textTheme: TextTheme(bodyMedium: TextStyle(color: p.tinta, fontSize: 14), bodySmall: TextStyle(color: p.redup, fontSize: 12)),
    inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: p.isian, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15), hintStyle: TextStyle(color: p.petunjuk, fontSize: 13), prefixIconColor: p.tinta, suffixIconColor: p.redup, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: p.biru, width: 1.4))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: p.tombol, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)), textStyle: const TextStyle(fontWeight: FontWeight.w700))),
  );
}
class Brand extends StatelessWidget {
 final bool compact;
 const Brand({super.key,this.compact=false});
 @override Widget build(BuildContext context) => compact ? Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.waves_rounded,color:context.palet.biru,size:27),SizedBox(width:8),Text('FloodSense',style:TextStyle(fontWeight:FontWeight.w800,color:context.palet.tinta,fontSize:18))]) : Column(children:[CircleAvatar(radius:34,backgroundColor:context.palet.lembut,child:Icon(Icons.waves_rounded,color:context.palet.biru,size:34)),SizedBox(height:16),Text('FloodSense',style:TextStyle(fontSize:25,fontWeight:FontWeight.w800,color:context.palet.biru)),SizedBox(height:4),Text('Sistem Pemantauan & Tanggap Banjir',textAlign:TextAlign.center),SizedBox(height:12),Pill('Portal terintegrasi BPBD, Warga & Relawan')]);
}
class Pill extends StatelessWidget {
 final String text; const Pill(this.text,{super.key});
 @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:context.palet.lembut,borderRadius:BorderRadius.circular(30)),child:Text(text,style:TextStyle(color:context.palet.biru,fontSize:11,fontWeight:FontWeight.w600),textAlign:TextAlign.center));
}
class InfoTile extends StatelessWidget {
 final IconData icon;final String title,subtitle;
 const InfoTile(this.icon,this.title,this.subtitle,{super.key});
 @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:context.palet.lembut,borderRadius:BorderRadius.circular(12)),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[CircleAvatar(backgroundColor:context.palet.lembutTua,child:Icon(icon,color:context.palet.biru,size:20)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:4),Text(subtitle,style:TextStyle(color:context.palet.redup,fontSize:12))]))]));
}
class Field extends StatelessWidget {
 final String label,hint; final IconData icon; final TextEditingController controller;final bool obscure; final Widget? suffix;final TextInputType? keyboard; final String? Function(String?)? validator;final void Function(String)? onChanged;
 const Field({super.key,required this.label,required this.hint,required this.icon,required this.controller,this.obscure=false,this.suffix,this.keyboard,this.validator,this.onChanged});
 @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:12)),const SizedBox(height:7),TextFormField(controller:controller,obscureText:obscure,keyboardType:keyboard,validator:validator,onChanged:onChanged,autocorrect:!obscure,enableSuggestions:!obscure,decoration:InputDecoration(hintText:hint,prefixIcon:Icon(icon,size:19),suffixIcon:suffix))]));
}
