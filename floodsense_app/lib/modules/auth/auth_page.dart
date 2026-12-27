import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api.dart';
import '../../core/theme.dart';
import '../../core/theme_cubit.dart';

class AuthPage extends StatefulWidget {
  final Api api;
  final void Function(Map<String, dynamic>) onAuthenticated;
  const AuthPage({super.key, required this.api, required this.onAuthenticated});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final identifier = TextEditingController(),
      name = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController(),
      password = TextEditingController(),
      invite = TextEditingController();
  bool registration = false,
      busy = false,
      hidden = true,
      remember = false,
      consent = false;
  String role = 'warga';
  String? region;
  String? error;
  List<String> regions = [];
  @override
  void initState() {
    super.initState();
    _remembered();
  }

  Future<void> _remembered() async {
    try {
      final p = await SharedPreferences.getInstance();
      if (!mounted || registration || identifier.text.isNotEmpty) return;
      final saved = p.getString('remembered_identifier');
      if (saved != null)
        setState(() {
          identifier.text = saved;
          remember = true;
        });
    } catch (_) {}
  }

  Future<void> loadRegions() async {
    try {
      final r = await widget.api.request('/regions');
      if (mounted)
        setState(() => regions = List<String>.from(r['regions'] as List));
    } catch (e) {
      if (mounted && registration) setState(() => error = e.toString());
    }
  }

  void switchMode(bool value) {
    if (busy) return;
    setState(() {
      registration = value;
      error = null;
      hidden = true;
      password.clear();
      invite.clear();
    });
    if (value && regions.isEmpty) loadRegions();
  }

  @override
  void dispose() {
    for (final c in [identifier, name, email, phone, password, invite]) {
      c.dispose();
    }
    super.dispose();
  }

  String? requiredValue(String? v) =>
      v == null || v.trim().isEmpty ? 'Wajib diisi' : null;
  bool get strong =>
      password.text.length >= 8 &&
      RegExp('[A-Za-z]').hasMatch(password.text) &&
      RegExp('[0-9]').hasMatch(password.text);
  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    if (registration && !consent) {
      setState(
        () =>
            error = 'Centang persetujuan penggunaan prototipe terlebih dahulu.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final user = await widget.api.authenticate(
        registration ? '/auth/register' : '/auth/login',
        registration
            ? {
                'name': name.text.trim(),
                'email': email.text.trim(),
                'phone': phone.text.trim(),
                'region': region,
                'role': role,
                'password': password.text,
                'consent': consent,
                if (role == 'admin') 'admin_invite': invite.text.trim(),
              }
            : {'identifier': identifier.text.trim(), 'password': password.text},
      );
      if (!registration) {
        try {
          final p = await SharedPreferences.getInstance();
          if (remember) {
            await p.setString('remembered_identifier', identifier.text.trim());
          } else {
            await p.remove('remembered_identifier');
          }
        } catch (_) {}
      }
      if (mounted) widget.onAuthenticated(user);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget passwordField() => Field(
    label: 'Kata Sandi',
    hint: registration ? 'Minimal 8 karakter' : 'Masukkan kata sandi',
    icon: Icons.lock_outline,
    controller: password,
    obscure: hidden,
    onChanged: (_) {
      if (registration) setState(() {});
    },
    validator: (v) {
      if (requiredValue(v) != null) return 'Masukkan kata sandi';
      if (registration && !strong) return 'Minimal 8 karakter, huruf dan angka';
      return null;
    },
    suffix: IconButton(
      tooltip: hidden ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
      onPressed: () => setState(() => hidden = !hidden),
      icon: Icon(
        hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        size: 19,
      ),
    ),
  );
  Widget errorBox() => error == null
      ? const SizedBox.shrink()
      : Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.palet.galatLatar,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            error!,
            style: TextStyle(color: context.palet.galat, fontSize: 12),
          ),
        );
  Widget submitButton(String label, IconData icon) => FilledButton(
    onPressed: busy ? null : submit,
    child: busy
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label),
              const SizedBox(width: 8),
              Icon(icon, size: 19),
            ],
          ),
  );
  Widget login() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Brand(compact: true), TombolTema()]),
      const SizedBox(height: 32),
      Text(
        'Masuk ke Akun Anda',
        style: TextStyle(
          fontSize: 27,
          fontWeight: FontWeight.w800,
          color: context.palet.tinta,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Masuk untuk melanjutkan ke FloodSense.',
        style: TextStyle(color: context.palet.redup, height: 1.5),
      ),
      const SizedBox(height: 26),
      errorBox(),
      Field(
        label: 'Email atau Nomor Telepon',
        hint: 'Email atau nomor HP',
        icon: Icons.alternate_email,
        controller: identifier,
        validator: requiredValue,
      ),
      passwordField(),
      Row(
        children: [
          Checkbox(
            value: remember,
            onChanged: busy
                ? null
                : (v) => setState(() => remember = v ?? false),
          ),
          const Expanded(
            child: Text('Ingat email/HP', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
      const SizedBox(height: 8),
      submitButton('Masuk', Icons.arrow_forward),
      const SizedBox(height: 20),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Belum punya akun?',
            style: TextStyle(color: context.palet.redup, fontSize: 13),
          ),
          TextButton(
            onPressed: busy ? null : () => switchMode(true),
            child: const Text('Daftar Sekarang'),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(
        'Prototipe akademik. Ikuti informasi resmi untuk keputusan keselamatan.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 11, color: context.palet.redup, height: 1.4),
      ),
    ],
  );
  Widget register() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          IconButton(
            tooltip: 'Kembali ke login',
            onPressed: busy ? null : () => switchMode(false),
            icon: const Icon(Icons.arrow_back),
          ),
          const Brand(compact: true),
        ],
      ),
      const SizedBox(height: 26),
      const Text(
        'Buat Akun Baru',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 5),
      Text(
        'Bergabung untuk pantau wilayah dan tanggap darurat banjir bersama FloodSense.',
        style: TextStyle(color: context.palet.redup),
      ),
      const SizedBox(height: 20),
      errorBox(),
      const Text(
        'Pilih Peran Akun',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: context.palet.lembut,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            for (final item in [
              ('warga', 'Warga', Icons.person_outline),
              ('relawan', 'Relawan', Icons.volunteer_activism_outlined),
              ('admin', 'Admin BPBD', Icons.shield_outlined),
            ])
              Expanded(
                child: InkWell(
                  onTap: busy ? null : () => setState(() => role = item.$1),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 2,
                    ),
                    decoration: BoxDecoration(
                      color: role == item.$1
                          ? context.palet.kartu
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          item.$3,
                          size: 17,
                          color: role == item.$1 ? context.palet.biru : context.palet.redup,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.$2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: role == item.$1 ? context.palet.biru : context.palet.redup,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 7),
      Text(
        role == 'admin'
            ? 'Pendaftaran admin hanya dengan undangan pengelola.'
            : role == 'relawan'
            ? 'Akun untuk koordinasi relawan dan bantuan.'
            : 'Akun untuk informasi wilayah dan pelaporan warga.',
        style: TextStyle(fontSize: 11, color: context.palet.redup),
      ),
      const SizedBox(height: 18),
      Field(
        label: 'Nama Lengkap',
        hint: 'cth. Budi Santoso',
        icon: Icons.badge_outlined,
        controller: name,
        validator: requiredValue,
      ),
      Field(
        label: 'Nomor WhatsApp / HP',
        hint: '0812 3456 7890',
        icon: Icons.phone_outlined,
        controller: phone,
        keyboard: TextInputType.phone,
        validator: requiredValue,
      ),
      Field(
        label: 'Alamat Email',
        hint: 'nama@email.com',
        icon: Icons.mail_outline,
        controller: email,
        keyboard: TextInputType.emailAddress,
        validator: (v) =>
            v == null ||
                !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())
            ? 'Masukkan email yang valid'
            : null,
      ),
      const Text(
        'Wilayah Domisili Pantauan',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 7),
      DropdownButtonFormField<String>(
        isExpanded: true,
        initialValue: region,
        items: regions
            .map(
              (r) => DropdownMenuItem(
                value: r,
                child: Text(r, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: busy || regions.isEmpty
            ? null
            : (v) => setState(() => region = v),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.location_on_outlined),
          hintText: 'Pilih kawasan pantauan',
        ),
        validator: (v) => v == null ? 'Pilih wilayah' : null,
      ),
      if (regions.isEmpty)
        TextButton(
          onPressed: loadRegions,
          child: const Text('Muat ulang daftar wilayah'),
        ),
      const SizedBox(height: 15),
      passwordField(),
      Row(
        children: [
          for (int i = 0; i < 3; i++)
            Expanded(
              child: Container(
                height: 4,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: strong
                      ? context.palet.biru
                      : password.text.isNotEmpty && i == 0
                      ? const Color(0xFFD9A23F)
                      : context.palet.lembut,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 5),
      Text(
        strong
            ? 'Kekuatan: syarat minimum terpenuhi'
            : 'Minimal 8 karakter dengan huruf dan angka',
        style: TextStyle(fontSize: 11, color: context.palet.redup),
      ),
      const SizedBox(height: 14),
      if (role == 'admin')
        Field(
          label: 'Kode Undangan Admin',
          hint: 'Diberikan oleh pengelola',
          icon: Icons.vpn_key_outlined,
          controller: invite,
          obscure: true,
          validator: requiredValue,
        ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: consent,
        onChanged: busy ? null : (v) => setState(() => consent = v ?? false),
        title: const Text(
          'Saya menyetujui penyimpanan data akun untuk pengujian prototipe FloodSense.',
          style: TextStyle(fontSize: 12),
        ),
        subtitle: Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Penggunaan data prototipe'),
                content: const Text(
                  'Nama, email, nomor HP, wilayah dan role disimpan di database lokal untuk pengujian akun. Kata sandi disimpan dalam bentuk hash. Gunakan data uji, bukan data pribadi warga. Kebijakan resmi belum diterbitkan.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Tutup'),
                  ),
                ],
              ),
            ),
            child: const Text('Informasi privasi'),
          ),
        ),
      ),
      const SizedBox(height: 8),
      submitButton('Daftar Akun', Icons.person_add_alt_1),
      const SizedBox(height: 20),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Sudah punya akun?',
            style: TextStyle(fontSize: 13, color: context.palet.redup),
          ),
          TextButton(
            onPressed: busy ? null : () => switchMode(false),
            child: const Text('Masuk di sini'),
          ),
        ],
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 900;
          final content = SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 40 : 18,
              vertical: 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: Form(
                  key: form,
                  child: registration ? register() : login(),
                ),
              ),
            ),
          );
          return wide
              ? Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: double.infinity,
                        color: navy,
                        padding: const EdgeInsets.all(42),
                        child: const Center(
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.waves_rounded,
                                  color: Colors.white,
                                  size: 62,
                                ),
                                SizedBox(height: 30),
                                Text(
                                  'FloodSense',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 40,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 18),
                                Text(
                                  'Informasi banjir,\nlebih mudah dijangkau.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 35,
                                    fontWeight: FontWeight.w700,
                                    height: 1.2,
                                  ),
                                ),
                                SizedBox(height: 20),
                                Text(
                                  'Informasi, pemantauan, dan koordinasi penanganan banjir dalam satu sistem.',
                                  style: TextStyle(
                                    color: Color(0xFFC9D2F8),
                                    fontSize: 16,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: content),
                  ],
                )
              : content;
        },
      ),
    ),
  );
}
