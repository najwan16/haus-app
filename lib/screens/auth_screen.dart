import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/haus_controller.dart';
import '../widgets/ui_bits.dart';

class AuthScreen extends StatefulWidget { const AuthScreen({super.key});
 @override State<AuthScreen> createState()=>_AuthScreenState(); }
class _AuthScreenState extends State<AuthScreen> {
  final email=TextEditingController(), pass=TextEditingController();
  final form=GlobalKey<FormState>(); bool register=false, obscure=true;
  @override void dispose(){email.dispose();pass.dispose();super.dispose();}
  @override Widget build(BuildContext context) {
    final c=context.watch<HausController>();
    return Scaffold(body:PagePad(child:SingleChildScrollView(child:Form(key:form,child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        space(44),const HausLogo(),space(22),Text('Minum lebih teratur.\nHari lebih nyaman.',
          style:Theme.of(context).textTheme.headlineMedium),space(10),
        const Text('HAUS membantu membangun kebiasaan minum dengan jadwal yang kamu pilih.'),
        space(34),HausPanel(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(register?'Buat akun':'Selamat datang kembali',style:Theme.of(context).textTheme.titleLarge),
          space(),TextFormField(controller:email,keyboardType:TextInputType.emailAddress,
            decoration:const InputDecoration(labelText:'Email',prefixIcon:Icon(Icons.mail_outline)),
            validator:(v)=>(v==null||!v.contains('@'))?'Masukkan email yang valid':null),
          space(12),TextFormField(controller:pass,obscureText:obscure,
            decoration:InputDecoration(labelText:'Kata sandi',prefixIcon:const Icon(Icons.lock_outline),
              suffixIcon:IconButton(onPressed:()=>setState(()=>obscure=!obscure),
                icon:Icon(obscure?Icons.visibility_outlined:Icons.visibility_off_outlined))),
            validator:(v)=>(v?.length??0)<6?'Minimal 6 karakter':null),
          if(c.error!=null)...[space(12),InfoNotice(c.error!)],
          space(20),ElevatedButton(onPressed:c.busy?null:() async {
            if(!form.currentState!.validate())return;
            if(register){await context.read<HausController>().signUp(email.text,pass.text);}
            else {await context.read<HausController>().signIn(email.text,pass.text);}
          },child:Text(c.busy?'Memproses...':(register?'Daftar':'Masuk'))),
          space(8),Center(child:TextButton(onPressed:c.busy?null:()=>setState(()=>register=!register),
            child:Text(register?'Sudah punya akun? Masuk':'Belum punya akun? Daftar')))
        ]))
      ])))));
  }
}
