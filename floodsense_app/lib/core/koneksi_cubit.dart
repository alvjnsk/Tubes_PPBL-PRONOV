import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// true = perangkat punya jaringan.
class KoneksiCubit extends Cubit<bool> {
  StreamSubscription<List<ConnectivityResult>>? _langganan;
  KoneksiCubit() : super(true);

  void _terima(List<ConnectivityResult> hasil) {
    if (!isClosed) emit(hasil.any((h) => h != ConnectivityResult.none));
  }

  Future<void> mulai() async {
    _langganan = Connectivity().onConnectivityChanged.listen(_terima);
    _terima(await Connectivity().checkConnectivity());
  }

  @override
  Future<void> close() {
    _langganan?.cancel();
    return super.close();
  }
}
