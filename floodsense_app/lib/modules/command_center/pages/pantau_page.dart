
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:video_player/video_player.dart';
import '../../../core/theme.dart';
import '../cubit/dashboard_cubit.dart';

class PantauPage extends StatelessWidget {
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;

  const PantauPage({
    super.key,
    required this.user,
    required this.onLogout,
  });

  static const List<String> _locations = [
    'Kab. Bandung, Bojongsoang',
    'Kab. Bandung, Dayeuhkolot',
    'Kab. Bandung, Baleendah',
    'Kab. Bandung, Rancaekek',
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        final d = state.data;
        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: const Brand(compact: true),
            actions: [
              IconButton(
                tooltip: 'Muat ulang sensor',
                onPressed: () => context.read<DashboardCubit>().loadDashboard(),
                icon: const Icon(Icons.refresh_rounded, color: navy),
              ),
              IconButton(
                tooltip: 'Keluar',
                onPressed: () => onLogout(),
                icon: const Icon(Icons.logout_rounded, color: navy),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => context.read<DashboardCubit>().loadDashboard(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('DATA SENSOR DEMO — bukan peringatan resmi. CCTV adalah kamera contoh atau sesuai label kamera, bukan bukti kondisi wilayah yang dipilih.'),
                )),
                if (state.error != null)
                  Padding(padding: const EdgeInsets.all(12), child: Text('Data tidak tersedia: ${state.error}')),
                if (state.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: LinearProgressIndicator(),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: blue, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          d.locationName,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (loc) => context.read<DashboardCubit>().loadDashboard(loc),
                        itemBuilder: (_) => _locations
                            .map((loc) => PopupMenuItem(value: loc, child: Text(loc)))
                            .toList(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: pale,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Ganti',
                            style: TextStyle(color: blue, fontWeight: FontWeight.w700, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (!state.isLoading && state.error == null) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [blue, navy]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.alertTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      RichText(
                        text: TextSpan(
                          style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                          children: [
                            TextSpan(text: d.alertPrefix),
                            TextSpan(
                              text: d.alertHighlight,
                              style: const TextStyle(
                                color: Colors.amberAccent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(text: d.alertSuffix),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(d.lastUpdated, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _metricCard(
                        icon: Icons.water_outlined,
                        title: 'Tinggi Muka Air',
                        value: '${d.waterLevelCm} cm',
                        subtitle: '${d.reservoirName} • ${d.waterLevelStatus}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _metricCard(
                        icon: Icons.cloud_outlined,
                        title: 'Curah Hujan',
                        value: '${d.rainfallMm} mm',
                        subtitle: 'Intensitas: ${d.rainfallStatus}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.videocam_outlined, color: blue, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'CCTV: ${d.cctvLocation}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                          ),
                          Pill(d.cctvStreetLevel),
                        ],
                      ),
                      if (d.cctvImageUrl.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _LiveCctvPlayer(
                            key: ValueKey(d.cctvImageUrl),
                            streamUrl: d.cctvImageUrl,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: pale,
            child: Icon(icon, color: blue, size: 19),
          ),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: navy)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: muted, fontSize: 11)),
        ],
      ),
    );
  }
}

class _LiveCctvPlayer extends StatefulWidget {
  final String streamUrl;

  const _LiveCctvPlayer({super.key, required this.streamUrl});

  @override
  State<_LiveCctvPlayer> createState() => _LiveCctvPlayerState();
}

class _LiveCctvPlayerState extends State<_LiveCctvPlayer> {
  VideoPlayerController? _controller;
  bool _isError = false;

  bool get _isHlsStream =>
      widget.streamUrl.toLowerCase().contains('.m3u8') ||
      widget.streamUrl.contains('/cctv/stream');

  @override
  void initState() {
    super.initState();
    if (_isHlsStream) {
      _initStream();
    }
  }

  Future<void> _initStream() async {
    _disposeController();
    setState(() => _isError = false);
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.streamUrl),
      formatHint: VideoFormat.hls,
    );
    _controller = controller;
    controller.addListener(_onPlayerChanged);

    try {
      await controller.initialize().timeout(const Duration(seconds: 20));
      if (!mounted || _controller != controller) return;
      await controller.setVolume(0);
      if (!mounted || _controller != controller) return;
      await controller.play();
      if (!mounted || _controller != controller) return;
      setState(() {});
    } catch (_) {
      if (mounted && _controller == controller) {
        _disposeController();
        setState(() => _isError = true);
      }
    }
  }

  void _onPlayerChanged() {
    final controller = _controller;
    if (mounted && controller != null && controller.value.hasError && !_isError) {
      setState(() => _isError = true);
    }
  }

  void _disposeController() {
    final controller = _controller;
    _controller = null;
    controller?.removeListener(_onPlayerChanged);
    controller?.dispose();
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Tetap dukung tampilan gambar statis apabila URL belum berupa stream .m3u8
    if (!_isHlsStream) {
      return Image.network(
        widget.streamUrl,
        height: 185,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          height: 120,
          color: pale,
          alignment: Alignment.center,
          child: const Text('Ilustrasi CCTV tidak tersedia'),
        ),
      );
    }

    if (_isError) {
      return Container(
        height: 185,
        width: double.infinity,
        color: pale,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.videocam_off_outlined, color: muted, size: 28),
            const SizedBox(height: 6),
            const Text(
              'Stream CCTV Kota Bandung terputus atau kamera sedang offline',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _initStream,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return Container(
        height: 185,
        width: double.infinity,
        color: Colors.black87,
        alignment: Alignment.center,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 10),
            Text(
              'Menghubungkan ke CCTV Kota Bandung...',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return Stack(
      children: [
        AspectRatio(
          aspectRatio: controller.value.aspectRatio > 0 ? controller.value.aspectRatio : 16 / 9,
          child: VideoPlayer(controller),
        ),
        Positioned(
          top: 10,
          left: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.red.shade700,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, color: Colors.white, size: 8),
                SizedBox(width: 5),
                Text(
                  'CCTV • BANDUNG',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
