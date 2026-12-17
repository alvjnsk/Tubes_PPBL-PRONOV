import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/api.dart';
import 'core/theme.dart';
import 'modules/auth/auth_page.dart';
import 'modules/early_warning/citizen_home.dart';
import 'modules/command_center/admin_home.dart';
import 'modules/command_center/cubit/dashboard_cubit.dart';
import 'modules/command_center/cubit/verifikasi_cubit.dart';
import 'modules/command_center/cubit/penanganan_cubit.dart';
import 'modules/assistance/volunteer_home.dart';

void main() => runApp(const FloodSenseApp());

class FloodSenseApp extends StatelessWidget {
  const FloodSenseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'FloodSense',
        debugShowCheckedModeBanner: false,
        theme: floodTheme(),
        home: const SessionGate(),
      );
}

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  final api = Api();
  Map<String, dynamic>? user;
  bool loggingOut = false;

  Future<void> logout() async {
    if (loggingOut) return;
    setState(() => loggingOut = true);
    try {
      await api.logout();
      if (mounted) setState(() => user = null);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal keluar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = user;
    if (u == null) {
      return AuthPage(api: api, onAuthenticated: (v) => setState(() => user = v));
    }

    final Widget home = switch (u['role']) {
      'warga' => CitizenHome(user: u, onLogout: logout, api: api),
      'admin' => AdminHome(user: u, onLogout: logout, api: api),
      'relawan' => VolunteerHome(user: u, onLogout: logout, api: api),
      _ => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: logout,
              child: const Text('Role tidak dikenal. Keluar.'),
            ),
          ),
        ),
    };

    final role = u['role'];
    final session = Stack(
      children: [
        home,
        if (loggingOut)
          const Positioned.fill(child: ColoredBox(
            color: Color(0x44000000), child: Center(child: CircularProgressIndicator()))),
      ],
    );
    if (role != 'admin' && role != 'warga') return session;
    return MultiBlocProvider(
      key: ValueKey('${u['id']}:$role'),
      providers: [
        BlocProvider(
          create: (_) => DashboardCubit(api: api)
            ..loadDashboard(u['region']?.toString()),
        ),
        BlocProvider(
          create: (_) => VerifikasiCubit(api: api)..loadReports(),
        ),
        if (role == 'admin') BlocProvider(
          create: (_) => PenangananCubit(api: api)..loadPenanganan(),
        ),
      ],
      child: session,
    );
  }
}
