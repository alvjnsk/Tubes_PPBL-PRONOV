import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/api.dart';
import '../../../core/theme.dart' show Field;

const _prefix = '/early-warning';

class ReportForm extends StatefulWidget{
 final Api api;final List<String> regions;final String initialRegion;final Future<void> Function() onSent;
 const ReportForm({super.key,required this.api,required this.regions,required this.initialRegion,required this.onSent});
 @override State<ReportForm> createState()=>_ReportFormState();
}
class _ReportFormState extends State<ReportForm>{
 final key=GlobalKey<FormState>();final location=TextEditingController(),description=TextEditingController(),lat=TextEditingController(),lng=TextEditingController(),water=TextEditingController();String? region,error,photoName,roadAccess;Uint8List? photo;bool busy=false;DateTime observed=DateTime.now();
 @override void initState(){super.initState();region=widget.regions.contains(widget.initialRegion)?widget.initialRegion:null;}
 @override void dispose(){location.dispose();description.dispose();lat.dispose();lng.dispose();water.dispose();super.dispose();}
 Future<void> pick()async{try{final r=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['jpg','jpeg','png'],withData:true);if(r==null||!mounted)return;final f=r.files.single;if(f.bytes==null||f.size>2097152){setState(()=>error='Foto maksimal 2 MB.');return;}setState((){photo=f.bytes;photoName=f.name;error=null;});}catch(e){if(mounted)setState(()=>error='$e');}}
 Future<void> locate() async {
   try {
     if (!await Geolocator.isLocationServiceEnabled()) throw Exception('Aktifkan layanan lokasi.');
     var permission = await Geolocator.checkPermission();
     if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
     if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
       throw Exception('Izin lokasi belum diberikan. Koordinat dapat diisi manual.');
     }
     final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(timeLimit: Duration(seconds: 12)));
     if (!mounted) return;
     setState(() {lat.text = p.latitude.toStringAsFixed(7); lng.text = p.longitude.toStringAsFixed(7); error=null;});
   } catch (e) {if(mounted)setState(()=>error='Lokasi tidak tersedia: $e');}
 }
 Future<void> pickTime()async{final d=await showDatePicker(context:context,initialDate:observed,firstDate:DateTime(2020),lastDate:DateTime.now());if(d==null||!mounted)return;final t=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(observed));if(t!=null&&mounted)setState(()=>observed=DateTime(d.year,d.month,d.day,t.hour,t.minute));}
 Future<void> submit()async{if(!key.currentState!.validate()||busy)return;if(region==null){setState(()=>error='Pilih wilayah.');return;}setState((){busy=true;error=null;});try{await widget.api.request('$_prefix/reports',body:{'region':region,'location':location.text.trim(),'description':description.text.trim(),if(water.text.trim().isNotEmpty)'water_cm':water.text.trim(),if(roadAccess!=null)'road_access':roadAccess,'observed_at':observed.toUtc().toIso8601String(),if(lat.text.trim().isNotEmpty)'lat':lat.text.trim(),if(lng.text.trim().isNotEmpty)'lng':lng.text.trim(),if(photo!=null)'photo':base64Encode(photo!)});if(mounted){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Laporan berhasil dikirim.')));await widget.onSent();}}catch(e){if(mounted)setState(()=>error='$e');}finally{if(mounted)setState(()=>busy=false);}}
 @override Widget build(BuildContext context)=>Card(elevation:0,child:Padding(padding:const EdgeInsets.all(20),child:Form(key:key,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Lapor kondisi banjir',style:TextStyle(fontSize:24,fontWeight:FontWeight.bold,color:Theme.of(context).colorScheme.onSurface)),const SizedBox(height:6),const Text('Laporkan pengamatan yang aman dilakukan. Laporan tidak langsung mengubah status risiko.'),const SizedBox(height:18),DropdownButton<String>(value:widget.regions.contains(region)?region:null,hint:const Text('Pilih wilayah'),isExpanded:true,items:widget.regions.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(x)=>setState(()=>region=x)),const SizedBox(height:12),Field(label:'Lokasi kejadian',hint:'Alamat / patokan',icon:Icons.place_outlined,controller:location,validator:(v)=>v==null||v.trim().isEmpty?'Lokasi wajib diisi':null),TextField(controller:lat,decoration:const InputDecoration(labelText:'Latitude (opsional)'),keyboardType:const TextInputType.numberWithOptions(signed:true,decimal:true)),const SizedBox(height:10),TextField(controller:lng,decoration:const InputDecoration(labelText:'Longitude (opsional)'),keyboardType:const TextInputType.numberWithOptions(signed:true,decimal:true)),const SizedBox(height:12),
      OutlinedButton.icon(onPressed:busy?null:locate,icon:const Icon(Icons.my_location),label:const Text('Gunakan lokasi saya')),
      const SizedBox(height:12),
      TextFormField(controller:water,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(labelText:'Perkiraan tinggi air (cm, opsional)'),
        validator:(v){if(v==null||v.trim().isEmpty)return null;final n=double.tryParse(v);return n==null||!n.isFinite||n<0||n>2000?'Masukkan angka 0–2000':null;}),
      const SizedBox(height:12),
      DropdownButton<String>(isExpanded:true,value:roadAccess,hint:const Text('Akses jalan (opsional)'),items:const ['Terputus','Roda 2 sulit','Bisa roda 4','Tidak diketahui'].map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:busy?null:(x)=>setState(()=>roadAccess=x)),
      const SizedBox(height:12),OutlinedButton.icon(onPressed:pickTime,icon:const Icon(Icons.schedule),label:Text('Waktu: ${observed.toString().substring(0,16)}')),const SizedBox(height:12),TextFormField(controller:description,maxLines:4,validator:(v)=>v==null||v.trim().isEmpty?'Uraian wajib diisi':null,decoration:const InputDecoration(labelText:'Uraian kondisi')),const SizedBox(height:14),OutlinedButton.icon(onPressed:busy?null:pick,icon:const Icon(Icons.add_a_photo_outlined),label:Text(photoName??'Pilih foto JPEG/PNG (opsional)')),if(photo!=null)...[Image.memory(photo!,height:140),TextButton(onPressed:()=>setState((){photo=null;photoName=null;}),child:const Text('Hapus foto'))],if(error!=null)Padding(padding:const EdgeInsets.all(8),child:Text(error!,style:const TextStyle(color:Colors.redAccent))),const SizedBox(height:12),FilledButton.icon(onPressed:busy?null:submit,icon:const Icon(Icons.send),label:Text(busy?'Mengirim…':'Kirim laporan'))]))));
}
