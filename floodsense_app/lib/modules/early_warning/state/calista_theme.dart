import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A reusable, module-safe theme provider. Teammates can adopt the same
/// preference at app root later, without using another preference key.
class CalistaThemeState {
  final bool dark, ready;
  const CalistaThemeState({this.dark = false, this.ready = false});
}
class CalistaThemeController extends Cubit<CalistaThemeState> {
  CalistaThemeController() : super(const CalistaThemeState());
  void _publish() {
    if (!isClosed) emit(CalistaThemeState(dark: _dark, ready: _ready && !_saving));
  }
  static const preferenceKey = 'floodsense.theme.dark';
  bool _dark = false;
  bool _ready = false;
  bool _disposed = false;
  bool _saving = false;
  bool get dark => state.dark;
  bool get ready => state.ready;

  Future<void> restore() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!_disposed) _dark = p.getBool(preferenceKey) ?? false;
    } catch (_) {
      // A blocked storage backend must not prevent the app from opening.
    } finally {
      if (!_disposed) {
        _ready = true;
        _publish();
      }
    }
  }

  Future<bool> toggle() async {
    if (!ready || _disposed) return false;
    _saving = true;
    _dark = !_dark;
    final value = _dark;
    _publish();
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setBool(preferenceKey, value);
    } catch (_) {
      return false;
    } finally {
      _saving = false;
      if (!_disposed) _publish();
    }
  }

  @override
  Future<void> close() {
    _disposed = true;
    return super.close();
  }
}

ThemeData calistaDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF8094FF), brightness: Brightness.dark,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFF111827),
    cardColor: const Color(0xFF202B3B),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: scheme.surfaceContainerHighest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none,
      ),
    ),
  );
}

/// Scope prevents dark colors from breaking legacy login/relawan or
/// Command Center screens that have hard-coded bright colors.
class CalistaThemeScope extends StatelessWidget {
  final Widget child;
  const CalistaThemeScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CalistaThemeController>(
      create: (_) => CalistaThemeController()..restore(),
      child: BlocBuilder<CalistaThemeController, CalistaThemeState>(
        builder: (context, settings) => Theme(
          data: settings.dark ? calistaDarkTheme() : Theme.of(context),
          child: child,
        ),
      ),
    );
  }
}

class CalistaThemeToggle extends StatelessWidget {
  const CalistaThemeToggle({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<CalistaThemeController>();
    return IconButton(
      tooltip: settings.dark ? 'Mode terang (Bright mode)' : 'Mode gelap (Dark mode)',
      onPressed: !settings.ready ? null : () async {
        final saved = await settings.toggle();
        if (!saved && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Tema berubah, tetapi preferensi gagal disimpan.'),
          ));
        }
      },
      icon: Icon(settings.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
    );
  }
}
