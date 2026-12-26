import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/api.dart';
import '../assistance/lacak_status_page.dart';
import 'early_warning_page.dart';
import '../command_center/cubit/dashboard_cubit.dart';
import '../command_center/pages/pantau_page.dart';

/// Calista is the single reporting/early-warning module; existing modules
/// remain separate and are opened using the same authenticated Api.
class CitizenHome extends StatelessWidget {
  final Api api;
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;
  const CitizenHome({super.key, required this.api, required this.user, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    void monitoring() {
      final dashboard = context.read<DashboardCubit>();
      Navigator.of(context).push(MaterialPageRoute(builder: (routeContext) =>
        BlocProvider.value(value: dashboard,
          child: PantauPage(user: user, onLogout: () async {
            Navigator.of(routeContext).pop();
            await onLogout();
          }))));
    }
    void assistance() => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => LacakStatusPage(api: api)));
    return EarlyWarningPage(
      api: api, user: user, onLogout: onLogout, admin: false,
      onOpenMonitoring: monitoring, onOpenAssistance: assistance,
    );
  }
}
