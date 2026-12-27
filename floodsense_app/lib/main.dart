import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/api.dart';
import 'core/koneksi_cubit.dart';
import 'core/local_db.dart';
import 'core/pref_service.dart';
import 'core/sesi_cubit.dart';
import 'core/theme.dart';
import 'core/theme_cubit.dart';
import 'modules/auth/auth_page.dart';
import 'modules/early_warning/citizen_home.dart';
import 'modules/command_center/admin_home.dart';
import 'modules/command_center/cubit/dashboard_cubit.dart';
import 'modules/command_center/cubit/penanganan_cubit.dart';
import 'modules/assistance/volunteer_home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await PrefService.buka(await SharedPreferences.getInstance(), const FlutterSecureStorage());
  runApp(FloodSenseApp(api: Api(db: kIsWeb ? null : LocalDb()), prefs: prefs));
}

class FloodSenseApp extends StatelessWidget {
  final Api api;
  final PrefService prefs;
  const FloodSenseApp({super.key, required this.api, required this.prefs});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => ThemeCubit(prefs)),
      BlocProvider(create: (_) => KoneksiCubit()..mulai()),
      BlocProvider(create: (_) => SesiCubit(api, prefs)..periksa()),
    ],
    child: BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (_, mode) => MaterialApp(title: 'FloodSense', debugShowCheckedModeBanner: false, theme: floodTheme(), darkTheme: floodTheme(Brightness.dark), themeMode: mode, home: const SessionGate()),
    ),
  );
}

class SessionGate extends StatelessWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context) => BlocConsumer<SesiCubit, SesiState>(
    listener: (context, s) {
      // Halaman modul berada di atas gerbang ini, jadi harus ditutup saat sesi berakhir.
      if (s.user == null) Navigator.popUntil(context, (r) => r.isFirst);
      if (s.pesan != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.pesan!)));
    },
    builder: (context, s) {
      final sesi = context.read<SesiCubit>(), api = sesi.api, u = s.user;
      if (u == null) return AuthPage(api: api, onAuthenticated: sesi.masuk);
      final Widget home = switch (u['role']) {
        'warga' => CitizenHome(user: u, onLogout: sesi.keluar, api: api),
        'admin' => AdminHome(user: u, onLogout: sesi.keluar, api: api),
        'relawan' => VolunteerHome(user: u, onLogout: sesi.keluar, api: api),
        _ => Scaffold(body: Center(child: TextButton(onPressed: sesi.keluar, child: const Text('Role tidak dikenal. Keluar.')))),
      };
      final role = u['role'];
      final layar = Stack(children: [home, if (s.sedangKeluar) const Positioned.fill(child: ColoredBox(color: Color(0x44000000), child: Center(child: CircularProgressIndicator())))]);
      if (role != 'admin' && role != 'warga') return layar;
      return MultiBlocProvider(
        key: ValueKey('${u['id']}:$role'),
        providers: [
          BlocProvider(create: (_) => DashboardCubit(api: api)..loadDashboard(u['region']?.toString())),
          if (role == 'admin') BlocProvider(create: (_) => PenangananCubit(api: api)..loadPenanganan()),
        ],
        child: layar,
      );
    },
  );
}
