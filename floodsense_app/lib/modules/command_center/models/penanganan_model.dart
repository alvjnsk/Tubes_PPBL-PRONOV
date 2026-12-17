class PenangananItemModel {
  final String id;
  final String statusLabel;
  final String location;
  final String title;
  final int progressPercent;
  final String teamCode;
  final String teamName;
  final String teamStatusNote;

  const PenangananItemModel({
    required this.id,
    required this.statusLabel,
    required this.location,
    required this.title,
    required this.progressPercent,
    required this.teamCode,
    required this.teamName,
    required this.teamStatusNote,
  });

  factory PenangananItemModel.fromJson(Map<String, dynamic> json) {
    return PenangananItemModel(
      id: json['id']?.toString() ?? '',
      statusLabel: json['status_label']?.toString() ?? 'AKTIF',
      location: json['location']?.toString() ?? '-',
      title: json['title']?.toString() ?? '-',
      progressPercent: int.tryParse(json['progress_percent']?.toString() ?? '15') ?? 15,
      teamCode: json['team_code']?.toString() ?? 'A1',
      teamName: json['team_name']?.toString() ?? 'Tim Alfa-1',
      teamStatusNote: json['team_status_note']?.toString() ?? 'Aktif',
    );
  }
}

class PenangananDashboardModel {
  final String sectorName;
  final int criticalPointsCount;
  final String criticalPointsSubtitle;
  final int fieldTeamsCount;
  final String fieldTeamsSubtitle;
  final int priorityCount;
  final bool hasUnreadNotification;
  final List<PenangananItemModel> activeItems;
  final String standbyTeamTitle;
  final String radioChannel;
  final String channelStatus;

  const PenangananDashboardModel({
    required this.sectorName,
    required this.criticalPointsCount,
    required this.criticalPointsSubtitle,
    required this.fieldTeamsCount,
    required this.fieldTeamsSubtitle,
    required this.priorityCount,
    required this.hasUnreadNotification,
    required this.activeItems,
    required this.standbyTeamTitle,
    required this.radioChannel,
    required this.channelStatus,
  });

  factory PenangananDashboardModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['active_items'] as List<dynamic>? ?? [];
    final standby = json['standby_team'] as Map<String, dynamic>? ?? {};

    return PenangananDashboardModel(
      sectorName: json['sector_name']?.toString() ?? 'Sektor Citarum, Bandung',
      criticalPointsCount: int.tryParse(json['critical_points_count']?.toString() ?? '0') ?? 0,
      criticalPointsSubtitle: json['critical_points_subtitle']?.toString() ?? 'Perlu respon segera',
      fieldTeamsCount: int.tryParse(json['field_teams_count']?.toString() ?? '0') ?? 0,
      fieldTeamsSubtitle: json['field_teams_subtitle']?.toString() ?? 'Regu aktif di lokasi',
      priorityCount: int.tryParse(json['priority_count']?.toString() ?? '0') ?? 0,
      hasUnreadNotification:
          json['has_unread_notification'] == true || json['has_unread_notification'] == 1,
      activeItems: rawItems
          .map((e) => PenangananItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      standbyTeamTitle: standby['team_title']?.toString() ?? 'Tim Alfa-1 (SAR) & Bravo-2',
      radioChannel: standby['radio_channel']?.toString() ?? 'Radio Ch-04',
      channelStatus: standby['channel_status']?.toString() ?? 'Saluran Terbuka',
    );
  }

  factory PenangananDashboardModel.initial() {
    return const PenangananDashboardModel(
      sectorName: 'Sektor Citarum, Bandung',
      criticalPointsCount: 0,
      criticalPointsSubtitle: 'Memuat data...',
      fieldTeamsCount: 0,
      fieldTeamsSubtitle: 'Memuat data...',
      priorityCount: 0,
      hasUnreadNotification: false,
      activeItems: [],
      standbyTeamTitle: 'Tim Alfa-1 (SAR) & Bravo-2',
      radioChannel: 'Radio Ch-04',
      channelStatus: 'Saluran Terbuka',
    );
  }
}