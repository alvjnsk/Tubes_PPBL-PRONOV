import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'pref_service.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  final PrefService prefs;
  ThemeCubit(this.prefs) : super(prefs.themeMode == 'dark' ? ThemeMode.dark : ThemeMode.light);

  Future<void> toggle() async {
    final mode = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    emit(mode);
    await prefs.saveTheme(mode.name);
  }
}

class TombolTema extends StatelessWidget {
  const TombolTema({super.key});

  @override
  Widget build(BuildContext context) {
    final gelap = context.watch<ThemeCubit>().state == ThemeMode.dark;
    return IconButton(
      tooltip: gelap ? 'Pakai mode terang' : 'Pakai mode gelap',
      icon: Icon(gelap ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () => context.read<ThemeCubit>().toggle(),
    );
  }
}
