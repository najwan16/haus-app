import 'package:flutter/material.dart';
import '../core/theme.dart';

class PagePad extends StatelessWidget {
  final Widget child;
  const PagePad({super.key, required this.child});
  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= 720 ? 32.0 : 20.0;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 18),
              child: child,
            ),
          ),
        );
      },
    ),
  );
}

class HausPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const HausPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFE5EFF2)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D17364A),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

class SectionHeader extends StatelessWidget {
  final String title;
  const SectionHeader(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class HausLogo extends StatelessWidget {
  final double size;
  const HausLogo({super.key, this.size = 68});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: mint,
      borderRadius: BorderRadius.circular(size * .34),
    ),
    child: Icon(Icons.water_drop_rounded, color: sea, size: size * .56),
  );
}

class InfoNotice extends StatelessWidget {
  final String message;
  const InfoNotice(this.message, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: 'Informasi: $message',
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF1D5A8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF7A4E00)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(color: ink)),
          ),
        ],
      ),
    ),
  );
}

Widget space([double h = 16]) => SizedBox(height: h);
