import 'package:flutter/material.dart';
import 'theme.dart';

/// Keterangan offline dan waktu data terakhir diambil dari server.
class BilahSinkron extends StatelessWidget {
  final bool offline;
  final DateTime? waktu;
  const BilahSinkron({super.key, required this.offline, required this.waktu});

  @override
  Widget build(BuildContext context) {
    final w = waktu?.toLocal();
    if (w == null) return const SizedBox.shrink();
    String d(int n) => n.toString().padLeft(2, '0');
    final teks = '${d(w.day)}/${d(w.month)} ${d(w.hour)}.${d(w.minute)}';
    final warna = context.palet.redup;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Icon(offline ? Icons.cloud_off_outlined : Icons.cloud_done_outlined, size: 16, color: warna),
        const SizedBox(width: 8),
        Expanded(child: Text(offline ? 'Offline. Data tersimpan per $teks' : 'Data per $teks', style: TextStyle(fontSize: 12, color: warna))),
      ]),
    );
  }
}
