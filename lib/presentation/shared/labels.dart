// P-7.1 – Kodların Türkçe karşılıkları ve tarih biçimi (KG-11)
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/models/enums.dart';

extension SeverityLabel on Severity {
  String get label => switch (this) {
        Severity.low => 'Düşük',
        Severity.medium => 'Orta',
        Severity.high => 'Yüksek',
        Severity.critical => 'Kritik',
      };

  /// Anlam yalnızca renkle verilmez (KG-05).
  IconData get icon => switch (this) {
        Severity.low => Icons.arrow_downward,
        Severity.medium => Icons.drag_handle,
        Severity.high => Icons.arrow_upward,
        Severity.critical => Icons.warning_amber,
      };
}

extension IncidentStatusLabel on IncidentStatus {
  String get label => switch (this) {
        IncidentStatus.open => 'Açık',
        IncidentStatus.investigating => 'İnceleniyor',
        IncidentStatus.contained => 'Kontrol altında',
        IncidentStatus.resolved => 'Çözüldü',
        IncidentStatus.closed => 'Kapatıldı',
      };

  /// Bu duruma geçiren düğmenin metni.
  String get action => switch (this) {
        IncidentStatus.investigating => 'İncelemeye al',
        IncidentStatus.contained => 'Kontrol altına al',
        IncidentStatus.resolved => 'Çözüldü olarak işaretle',
        _ => label,
      };
}

extension ShiftStatusLabel on ShiftStatus {
  String get label => switch (this) {
        ShiftStatus.planned => 'Planlandı',
        ShiftStatus.active => 'Yürürlükte',
        ShiftStatus.handingOver => 'Devrediliyor',
        ShiftStatus.closed => 'Kapandı',
      };
}

extension HandoverStatusLabel on HandoverStatus {
  String get label => switch (this) {
        HandoverStatus.draft => 'Hazırlanıyor',
        HandoverStatus.submitted => 'Gönderildi',
        HandoverStatus.completed => 'Tamamlandı',
        HandoverStatus.cancelled => 'İptal edildi',
      };
}

extension HandoverItemStatusLabel on HandoverItemStatus {
  String get label => switch (this) {
        HandoverItemStatus.draft => 'Taslak',
        HandoverItemStatus.pending => 'Bekliyor',
        HandoverItemStatus.accepted => 'Kabul edildi',
        HandoverItemStatus.rejected => 'Reddedildi',
        HandoverItemStatus.settled => 'Sonuçlandı',
      };
}

extension HandoverDecisionLabel on HandoverDecision {
  String get label => switch (this) {
        HandoverDecision.assignToIncoming => 'Gelen nöbetçiye ata',
        HandoverDecision.takeOver => 'Kendi üstüme al',
        HandoverDecision.sendBack => 'Düzeltmeye gönder',
      };
}

extension OutcomeLabel on IncidentOutcome {
  String get label => switch (this) {
        IncidentOutcome.truePositive => 'Gerçek olay',
        IncidentOutcome.falsePositive => 'Yanlış alarm',
        IncidentOutcome.duplicate => 'Başka bir olayın tekrarı',
        IncidentOutcome.benign => 'Zararsız',
      };
}

extension EvidenceTypeLabel on EvidenceType {
  String get label => switch (this) {
        EvidenceType.file => 'Dosya',
        EvidenceType.diskImage => 'Disk imajı',
        EvidenceType.log => 'Günlük kaydı',
        EvidenceType.screenshot => 'Ekran görüntüsü',
        EvidenceType.networkCapture => 'Ağ kaydı',
        EvidenceType.other => 'Diğer',
      };
}

extension CustodyTypeLabel on CustodyType {
  String get label => switch (this) {
        CustodyType.collected => 'Alındı',
        CustodyType.transferred => 'El değiştirdi',
        CustodyType.hashVerified => 'Özet eşleşti',
        CustodyType.hashMismatch => 'Özet eşleşmedi',
        CustodyType.voided => 'Geçersiz sayıldı',
      };

  IconData get icon => switch (this) {
        CustodyType.collected => Icons.inventory_2_outlined,
        CustodyType.transferred => Icons.swap_horiz,
        CustodyType.hashVerified => Icons.verified_outlined,
        CustodyType.hashMismatch => Icons.gpp_bad_outlined,
        CustodyType.voided => Icons.block,
      };
}

extension AssetTypeLabel on AssetType {
  String get label => switch (this) {
        AssetType.server => 'Sunucu',
        AssetType.workstation => 'İş istasyonu',
        AssetType.network => 'Ağ cihazı',
        AssetType.account => 'Hesap',
        AssetType.application => 'Uygulama',
      };
}

extension CriticalityLabel on Criticality {
  String get label => switch (this) {
        Criticality.low => 'Düşük kritiklik',
        Criticality.medium => 'Orta kritiklik',
        Criticality.high => 'Yüksek kritiklik',
      };
}

extension IndicatorTypeLabel on IndicatorType {
  String get label => switch (this) {
        IndicatorType.ipv4 => 'IPv4',
        IndicatorType.ipv6 => 'IPv6',
        IndicatorType.domain => 'Alan adı',
        IndicatorType.url => 'URL',
        IndicatorType.md5 => 'MD5',
        IndicatorType.sha1 => 'SHA-1',
        IndicatorType.sha256 => 'SHA-256',
      };
}

extension RunStatusLabel on RunStatus {
  String get label => switch (this) {
        RunStatus.running => 'Sürüyor',
        RunStatus.completed => 'Tamamlandı',
        RunStatus.aborted => 'İptal edildi',
      };
}

extension UserStatusLabel on UserStatus {
  String get label => switch (this) {
        UserStatus.pendingApproval => 'Onay bekliyor',
        UserStatus.active => 'Etkin',
        UserStatus.disabled => 'Pasif',
      };
}

extension ThemePreferenceLabel on ThemePreference {
  String get label => switch (this) {
        ThemePreference.system => 'Cihazla aynı',
        ThemePreference.light => 'Açık',
        ThemePreference.dark => 'Koyu',
      };

  ThemeMode get mode => switch (this) {
        ThemePreference.system => ThemeMode.system,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.dark => ThemeMode.dark,
      };
}

extension AuditActionLabel on AuditAction {
  String get label => switch (this) {
        AuditAction.itemAccepted => 'Kalem kabulü',
        AuditAction.itemRejected => 'Kalem reddi',
        AuditAction.itemDecided => 'Kalem kararı',
        AuditAction.handoverCompleted => 'Devir tamamlama',
        AuditAction.incomingChanged => 'Gelen nöbetçi değişikliği',
        AuditAction.incidentClosed => 'Olay kapatma',
        AuditAction.incidentReopened => 'Olayı yeniden açma',
        AuditAction.severityLowered => 'Önem düşürme',
        AuditAction.incidentAssigned => 'Olay atama',
        AuditAction.evidenceVoided => 'Kanıt geçersiz sayma',
        AuditAction.roleChanged => 'Rol değişikliği',
        AuditAction.teamChanged => 'Ekip değişikliği',
        AuditAction.statusChanged => 'Hesap durumu değişikliği',
      };
}

abstract final class Dates {
  static String day(DateTime t) =>
      DateFormat('d MMMM y', 'tr').format(t.toLocal());
  static String time(DateTime t) => DateFormat('HH.mm', 'tr').format(t.toLocal());
  static String full(DateTime? t) => t == null
      ? '—'
      : DateFormat('d MMM y, HH.mm', 'tr').format(t.toLocal());

  /// SD-16: gece yarısını geçen vardiyada iki tarih de yazılır.
  static String range(DateTime from, DateTime to) {
    final a = from.toLocal(), b = to.toLocal();
    final sameDay = a.year == b.year && a.month == b.month && a.day == b.day;
    final short = DateFormat('d MMM', 'tr');
    return sameDay
        ? '${short.format(a)}, ${time(a)} – ${time(b)}'
        : '${short.format(a)} ${time(a)} – ${short.format(b)} ${time(b)}';
  }

  static String duration(Duration? value) {
    if (value == null) return '—';
    final d = value.abs();
    if (d.inMinutes < 1) return '1 dk\'dan az';
    if (d.inHours < 1) return '${d.inMinutes} dk';
    if (d.inDays < 1) {
      final minutes = d.inMinutes % 60;
      return minutes == 0
          ? '${d.inHours} sa'
          : '${d.inHours} sa $minutes dk';
    }
    return '${d.inDays} gün ${d.inHours % 24} sa';
  }

  static String ago(DateTime? t, DateTime now) =>
      t == null ? '—' : '${duration(now.difference(t))} önce';
}
