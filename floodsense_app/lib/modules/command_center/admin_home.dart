import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import '../assistance/antrean_verifikasi_page.dart';
import '../early_warning/early_warning_page.dart';
import 'cubit/dashboard_cubit.dart';
import 'pages/pantau_page.dart';
import 'cubit/penanganan_cubit.dart';
import 'cubit/verifikasi_cubit.dart';
import 'pages/penanganan_page.dart';

/// Calista is the single reporting/early-warning module; existing modules
/// remain separate and are opened using the same authenticated Api.
class AdminHome extends StatelessWidget {
  final Api api;
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;
  const AdminHome({super.key, required this.api, required this.user, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    // Layar Command Center memakai warna terang tetap, jadi dibuka dengan tema terang.
    void monitoring() {
      final dashboard = context.read<DashboardCubit>();
      Navigator.of(context).push(MaterialPageRoute(builder: (routeContext) =>
        Theme(data: floodTheme(), child: BlocProvider.value(value: dashboard,
          child: PantauPage(user: user, onLogout: () async {
            Navigator.of(routeContext).pop();
            await onLogout();
          })))));
    }
    void assistance() => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => AntreanVerifikasiPage(api: api)));

    void response() {
      final cubit = context.read<PenangananCubit>();
      Navigator.of(context).push(MaterialPageRoute(builder: (routeContext) =>
        Theme(data: floodTheme(), child: MultiBlocProvider(providers: [
          BlocProvider.value(value: cubit),
          BlocProvider(create: (_) => VerifikasiCubit(api: api)..loadReports()),
        ], child: PenangananPage(onLogout: () async {
            Navigator.of(routeContext).pop();
            await onLogout();
          })))));
    }
    return EarlyWarningPage(
      api: api, user: user, onLogout: onLogout, admin: true,
      onOpenMonitoring: monitoring, onOpenAssistance: assistance,
      onOpenResponse: response,
    );
  }
}
