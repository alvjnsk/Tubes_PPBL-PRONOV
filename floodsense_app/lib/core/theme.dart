import 'package:flutter/material.dart';
const blue = Color(0xFF1B5685);
const navy = Color(0xFF102E46);
const bg = Color(0xFFF4F7FA);
const pale = Color(0xFFE6F1F5);
const muted = Color(0xFF526776);
ThemeData floodTheme() => ThemeData(
  useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor:blue,primary:blue,surface:Colors.white), scaffoldBackgroundColor:bg,
  fontFamily: 'Inter',
  appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: navy, elevation: 0, centerTitle: false),
  dividerColor: const Color(0xFFDCE6EB),
  textTheme: const TextTheme(bodyMedium:TextStyle(color:navy,fontSize:14),bodySmall:TextStyle(color:muted,fontSize:12)),
  inputDecorationTheme: InputDecorationTheme(filled:true,fillColor:const Color(0xFFF0F5F7),contentPadding:const EdgeInsets.symmetric(horizontal:14,vertical:15),hintStyle:const TextStyle(color:Color(0xFF81919D),fontSize:13),prefixIconColor:navy,suffixIconColor:muted,border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide.none),focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:const BorderSide(color:blue,width:1.4))),
  filledButtonTheme: FilledButtonThemeData(style:FilledButton.styleFrom(backgroundColor:blue,foregroundColor:Colors.white,minimumSize:const Size.fromHeight(48),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(9)),textStyle:const TextStyle(fontWeight:FontWeight.w700))),
);
class Brand extends StatelessWidget {
 final bool compact;
 const Brand({super.key,this.compact=false});
 @override Widget build(BuildContext context) => compact ? const Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.waves_rounded,color:blue,size:27),SizedBox(width:8),Text('FloodSense',style:TextStyle(fontWeight:FontWeight.w800,color:navy,fontSize:18))]) : const Column(children:[CircleAvatar(radius:34,backgroundColor:pale,child:Icon(Icons.waves_rounded,color:blue,size:34)),SizedBox(height:16),Text('FloodSense',style:TextStyle(fontSize:25,fontWeight:FontWeight.w800,color:blue)),SizedBox(height:4),Text('Sistem Pemantauan & Tanggap Banjir',textAlign:TextAlign.center),SizedBox(height:12),Pill('Portal terintegrasi BPBD, Warga & Relawan')]);
}
class Pill extends StatelessWidget {
 final String text; const Pill(this.text,{super.key});
 @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:pale,borderRadius:BorderRadius.circular(30)),child:Text(text,style:const TextStyle(color:blue,fontSize:11,fontWeight:FontWeight.w600),textAlign:TextAlign.center));
}
class InfoTile extends StatelessWidget {
 final IconData icon;final String title,subtitle;
 const InfoTile(this.icon,this.title,this.subtitle,{super.key});
 @override Widget build(BuildContext context)=>Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:pale,borderRadius:BorderRadius.circular(12)),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[CircleAvatar(backgroundColor:const Color(0xFFD2E9EC),child:Icon(icon,color:blue,size:20)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontWeight:FontWeight.w700)),const SizedBox(height:4),Text(subtitle,style:const TextStyle(color:muted,fontSize:12))]))]));
}
class Field extends StatelessWidget {
 final String label,hint; final IconData icon; final TextEditingController controller;final bool obscure; final Widget? suffix;final TextInputType? keyboard; final String? Function(String?)? validator;final void Function(String)? onChanged;
 const Field({super.key,required this.label,required this.hint,required this.icon,required this.controller,this.obscure=false,this.suffix,this.keyboard,this.validator,this.onChanged});
 @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontWeight:FontWeight.w600,fontSize:12)),const SizedBox(height:7),TextFormField(controller:controller,obscureText:obscure,keyboardType:keyboard,validator:validator,onChanged:onChanged,autocorrect:!obscure,enableSuggestions:!obscure,decoration:InputDecoration(hintText:hint,prefixIcon:Icon(icon,size:19),suffixIcon:suffix))]));
}
