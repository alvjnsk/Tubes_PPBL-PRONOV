enum WaterSeverity { critical, warning, normal }

class LaporanWargaModel {
  final String id;
  final String initials;
  final String reporterName;
  final String timeAgo;
  final String location;
  final String district;
  final int waterLevelCm;
  final WaterSeverity severity;
  final String roadAccess;
  final bool isRoadBlocked;
  final String? imageUrl;
  final bool isVerified;

  const LaporanWargaModel({
    required this.id,
    required this.initials,
    required this.reporterName,
    required this.timeAgo,
    required this.location,
    required this.district,
    required this.waterLevelCm,
    required this.severity,
    required this.roadAccess,
    required this.isRoadBlocked,
    this.imageUrl,
    required this.isVerified,
  });

  factory LaporanWargaModel.fromJson(Map<String, dynamic> json) {
    final sevStr = json['severity']?.toString().toLowerCase() ?? 'normal';
    final severity = switch (sevStr) {
      'critical' => WaterSeverity.critical,
      'warning' => WaterSeverity.warning,
      _ => WaterSeverity.normal,
    };

    return LaporanWargaModel(
      id: json['id']?.toString() ?? '',
      initials: json['initials']?.toString() ?? 'WG',
      reporterName: json['reporter_name']?.toString() ?? 'Warga',
      timeAgo: json['time_ago']?.toString() ?? 'Baru saja',
      location: json['location']?.toString() ?? '-',
      district: json['district']?.toString() ?? 'Bojongsoang',
      waterLevelCm: int.tryParse(json['water_level_cm']?.toString() ?? '0') ?? 0,
      severity: severity,
      roadAccess: json['road_access']?.toString() ?? '-',
      isRoadBlocked: json['is_road_blocked'] == true || json['is_road_blocked'] == 1,
      imageUrl: json['image_url']?.toString(),
      isVerified: json['is_verified'] == true || json['is_verified'] == 1,
    );
  }
}