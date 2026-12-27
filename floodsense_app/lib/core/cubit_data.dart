import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'api.dart';
import 'koneksi_cubit.dart';

/// Dasar Cubit yang menampilkan data tersimpan lebih dulu, lalu menyinkronkannya dengan server.
abstract class CubitData<S> extends Cubit<S> {
  final Api api;
  CubitData(this.api, super.initialState);

  Future<void> sinkron();
  void tandaiOffline();

  /// Halaman bisa ditutup sebelum respons datang.
  void perbarui(S baru) {
    if (!isClosed) emit(baru);
  }

  Future<void> simpanCache(String key, Object? isi) async {
    if (!isClosed) await api.db?.save(key, jsonEncode(isi));
  }

  Future<({Object? isi, DateTime waktu})?> bacaCache(String key) async {
    final baris = await api.db?.read(key);
    return baris == null ? null : (isi: jsonDecode(baris.json), waktu: baris.syncedAt);
  }
}

/// Jaringan kembali: sinkron otomatis. Jaringan putus: tandai offline.
class PantauKoneksi<C extends CubitData<Object?>> extends StatelessWidget {
  final Widget child;
  const PantauKoneksi({super.key, required this.child});

  @override
  Widget build(BuildContext context) => BlocListener<KoneksiCubit, bool>(
    listener: (context, online) => online ? context.read<C>().sinkron() : context.read<C>().tandaiOffline(),
    child: child,
  );
}
