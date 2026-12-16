class FloodDashboardModel {
  final String locationName;
  final String alertTitle;
  final String alertPrefix;
  final String alertHighlight;
  final String alertSuffix;
  final String lastUpdated;
  final String reservoirName;
  final int waterLevelCm;
  final String waterLevelStatus;
  final int rainfallMm;
  final String rainfallStatus;
  final String cctvLocation;
  final String cctvStreetLevel;
  final String cctvImageUrl;
  final bool hasUnreadNotification;

  const FloodDashboardModel({
    required this.locationName,
    required this.alertTitle,
    required this.alertPrefix,
    required this.alertHighlight,
    required this.alertSuffix,
    required this.lastUpdated,
    required this.reservoirName,
    required this.waterLevelCm,
    required this.waterLevelStatus,
    required this.rainfallMm,
    required this.rainfallStatus,
    required this.cctvLocation,
    required this.cctvStreetLevel,
    required this.cctvImageUrl,
    required this.hasUnreadNotification,
  });

  factory FloodDashboardModel.fromJson(Map<String, dynamic> json) {
    return FloodDashboardModel(
      locationName: json['location_name']?.toString() ?? 'Kab. Bandung, Bojongsoang',
      alertTitle: json['alert_title']?.toString() ?? 'Status Bahaya Banjir',
      alertPrefix: json['alert_prefix']?.toString() ?? 'Ketinggian air tercatat ',
      alertHighlight: json['alert_highlight']?.toString() ?? '50 cm',
      alertSuffix: json['alert_suffix']?.toString() ?? '',
      lastUpdated: json['last_updated']?.toString() ?? '-',
      reservoirName: json['reservoir_name']?.toString() ?? 'Waduk Saguling',
      waterLevelCm: int.tryParse(json['water_level_cm']?.toString() ?? '0') ?? 0,
      waterLevelStatus: json['water_level_status']?.toString() ?? 'Stabil',
      rainfallMm: int.tryParse(json['rainfall_mm']?.toString() ?? '0') ?? 0,
      rainfallStatus: json['rainfall_status']?.toString() ?? 'Normal',
      cctvLocation: json['cctv_location']?.toString() ?? 'Jembatan Dayeuhkolot',
      cctvStreetLevel: json['cctv_street_level']?.toString() ?? 'Ketinggian jalan: 0 cm',
      cctvImageUrl: json['cctv_image_url']?.toString() ?? '',
      hasUnreadNotification:
          json['has_unread_notification'] == true || json['has_unread_notification'] == 1,
    );
  }

  factory FloodDashboardModel.initial({String location = 'Kab. Bandung, Bojongsoang'}) {
    return FloodDashboardModel(
      locationName: location,
      alertTitle: 'Memuat Status Wilayah...',
      alertPrefix: 'Mengambil data sensor ',
      alertHighlight: '-',
      alertSuffix: ' dari server FloodSense.',
      lastUpdated: 'Menghubungkan...',
      reservoirName: 'Waduk Saguling',
      waterLevelCm: 0,
      waterLevelStatus: 'Memuat',
      rainfallMm: 0,
      rainfallStatus: 'Memuat',
      cctvLocation: 'Pantauan CCTV',
      cctvStreetLevel: 'Ketinggian jalan: -',
      cctvImageUrl: '',
      hasUnreadNotification: false,
    );
  }
}