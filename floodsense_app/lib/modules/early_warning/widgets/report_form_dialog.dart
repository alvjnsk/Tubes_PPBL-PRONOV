import 'package:flutter/material.dart';
import '../data/early_warning_cache.dart' show Data;

class FieldSpec{final String key,label,initial;final int lines;const FieldSpec(this.key,this.label,{this.initial='',this.lines=1});}
Future<Data?> formDialog(BuildContext context,String title,List<FieldSpec> specs,{List<String> choice=const [],String choiceKey='choice'})async{
 final controllers={for(final f in specs)f.key:TextEditingController(text:f.initial)};String? selected=choice.isEmpty?null:choice.first;
 try{return await showDialog<Data>(context:context,builder:(c)=>StatefulBuilder(builder:(c,set)=>AlertDialog(title:Text(title),content:SizedBox(width:450,child:SingleChildScrollView(child:Column(children:[if(choice.isNotEmpty)DropdownButton<String>(isExpanded:true,value:selected,items:choice.map((x)=>DropdownMenuItem(value:x,child:Text(x))).toList(),onChanged:(x)=>set(()=>selected=x)),for(final f in specs)Padding(padding:const EdgeInsets.only(bottom:12),child:TextField(controller:controllers[f.key],maxLines:f.lines,decoration:InputDecoration(labelText:f.label)))]))),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Batal')),TextButton(onPressed:()=>Navigator.pop(c,{for(final f in specs)f.key:controllers[f.key]!.text.trim(),if(selected!=null)choiceKey:selected}),child:const Text('Simpan'))])));}finally{for(final t in controllers.values){t.dispose();}}
}

