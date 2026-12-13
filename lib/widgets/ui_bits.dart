import 'package:flutter/material.dart';
import '../core/theme.dart';
class PagePad extends StatelessWidget {
  final Widget child;
  const PagePad({super.key, required this.child});
  @override Widget build(BuildContext context) => SafeArea(child: Center(
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520),
      child: Padding(padding: const EdgeInsets.fromLTRB(20,16,20,18), child: child))));
}
class HausPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const HausPanel({super.key,required this.child,this.padding=const EdgeInsets.all(20)});
  @override Widget build(BuildContext context) => Container(
    padding:padding, decoration: BoxDecoration(color:Colors.white,
      borderRadius:BorderRadius.circular(24)), child:child);
}
class SectionHeader extends StatelessWidget {
  final String title;
  const SectionHeader(this.title,{super.key});
  @override Widget build(BuildContext context) => Padding(padding:const EdgeInsets.symmetric(vertical:12),
    child:Text(title,style:Theme.of(context).textTheme.titleLarge));
}
class HausLogo extends StatelessWidget {
  final double size;
  const HausLogo({super.key, this.size=68});
  @override Widget build(BuildContext context) => Container(width:size,height:size,
    decoration:BoxDecoration(color:mint,borderRadius:BorderRadius.circular(size*.34)),
    child:Icon(Icons.water_drop_rounded,color:sea,size:size*.56));
}
class InfoNotice extends StatelessWidget {
  final String message;
  const InfoNotice(this.message,{super.key});
  @override Widget build(BuildContext context)=>Container(
    padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:const Color(0xFFFFF0DC),
      borderRadius:BorderRadius.circular(14)),
    child:Row(children:[const Icon(Icons.info_outline,color:Color(0xFF996018)),
      const SizedBox(width:10),Expanded(child:Text(message,style:const TextStyle(color:ink)))]));
}
Widget space([double h=16])=>SizedBox(height:h);
