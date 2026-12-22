// P-4.2, P-8.1 – Vardiya kuralları (IK-01, IK-02)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/shift.dart';
import '../models/team.dart';
import '../rule_violation.dart';
import '../validation/limits.dart';

/// FR-83: aynı vardiyanın hangi günlerde yineleneceği.
enum ShiftRepeat { once, daily, weekdays }

abstract final class ShiftPolicy {
  static const minDuration = Duration(hours: 1);
  static const maxDuration = Duration(hours: 24);

  /// Tek kayıtta en çok bir aylık plan yapılır.
  static const maxSeries = 31;

  /// Planı, [until] günü dahil her uygun gün için ayrı bir vardiyaya çevirir.
  /// Saatler takvimden hesaplanır; yaz saati geçişinde 04.00 yine 04.00 kalır.
  static List<Shift> expand(Shift plan, ShiftRepeat repeat, DateTime until) {
    if (repeat == ShiftRepeat.once) return [plan];
    final from = plan.startsAt.toLocal(), to = plan.endsAt.toLocal();
    DateTime moved(DateTime t, int days) =>
        DateTime(t.year, t.month, t.day + days, t.hour, t.minute);
    final lastDay = DateTime(until.year, until.month, until.day + 1);
    final series = <Shift>[];
    for (var i = 0; moved(from, i).isBefore(lastDay); i++) {
      final start = moved(from, i);
      final weekend = start.weekday > DateTime.friday;
      if (repeat == ShiftRepeat.weekdays && weekend) continue;
      series.add(plan.onDates(start, moved(to, i)));
      if (series.length > maxSeries) {
        throw const RuleViolation('FR-83',
            'Tek seferde en çok 31 vardiya planlanır. Daha yakın bir son gün seç.');
      }
    }
    if (series.isEmpty) {
      throw const RuleViolation('FR-83',
          'Seçtiğin aralıkta uygun gün yok. Son günü kontrol et.');
    }
    return series;
  }

  /// Şu anki nöbetçiden sonra sıradaki vardiya. Süresi geçmiş plan (SD-29) ve
  /// nöbetçinin kendi sonraki vardiyası (IK-06) atlanır.
  static Shift? nextFor({
    required Shift? current,
    required Iterable<Shift> upcoming,
    required DateTime now,
  }) {
    final candidates = [
      for (final s in upcoming)
        if (s.status == ShiftStatus.planned &&
            s.endsAt.isAfter(now) &&
            s.ownerId != current?.ownerId)
          s,
    ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return candidates.firstOrNull;
  }

  /// SD-29: hiç başlatılmadan süresi geçen vardiya.
  static bool isMissed(Shift shift, DateTime now) =>
      shift.status == ShiftStatus.planned &&
      shift.incomingHandoverId == null &&
      !shift.endsAt.isAfter(now);

  /// Yeni ya da değiştirilmiş planı denetler. [othersOfOwner], nöbetçinin
  /// kapanmamış diğer vardiyalarıdır.
  static void checkPlan({
    required AppUser actor,
    required Team team,
    required Shift plan,
    required AppUser owner,
    required Iterable<Shift> othersOfOwner,
  }) {
    _requireAdmin(actor);
    if (team.archived) {
      throw const RuleViolation(
          'FR-17', 'Arşivlenmiş ekibe vardiya planlanamaz.');
    }
    if (!Limits.shiftName.accepts(plan.name)) {
      throw RuleViolation('FR-18', Limits.shiftName.message);
    }
    final duration = plan.endsAt.difference(plan.startsAt);
    if (duration < minDuration || duration > maxDuration) {
      throw const RuleViolation('FR-18',
          'Vardiya 1 ile 24 saat arasında sürmeli. Bitiş saatini kontrol et.');
    }
    if (!owner.isActive || !owner.standsWatch || owner.teamId != team.id) {
      throw const RuleViolation('IK-02',
          'Nöbetçi, bu ekipten etkin bir analist olmalı.');
    }
    final clash = othersOfOwner.any((s) =>
        s.id != plan.id &&
        s.status != ShiftStatus.closed &&
        s.startsAt.isBefore(plan.endsAt) &&
        plan.startsAt.isBefore(s.endsAt));
    if (clash) {
      // SD-28: seride hangi günün takıldığı söylenir.
      final day = plan.startsAt.toLocal();
      throw RuleViolation('IK-02',
          'Bu kişinin ${day.day}.${day.month}.${day.year} günü aynı saatlerde '
          'başka bir vardiyası var. Hiçbir vardiya kaydedilmedi.');
    }
  }

  /// FR-19: yalnızca başlamamış ve bir devrin hedefi olmayan vardiya.
  static void checkEditable({required AppUser actor, required Shift shift}) {
    _requireAdmin(actor);
    if (shift.status != ShiftStatus.planned) {
      throw const RuleViolation(
          'FR-19', 'Başlamış ya da kapanmış vardiya değiştirilemez.');
    }
    if (shift.incomingHandoverId != null) {
      throw const RuleViolation('FR-19',
          'Bu vardiyaya devir yapılıyor. Nöbetçiyi vardiya detayından değiştir.');
    }
  }

  /// SD-10: ekibin yürürlükte vardiyası yokken ilk vardiya devirsiz başlar.
  static Shift startFirst({
    required AppUser actor,
    required Team team,
    required Shift shift,
  }) {
    if (!actor.isActive || shift.ownerId != actor.uid) {
      throw const RuleViolation(
          'IK-02', 'Vardiyayı yalnızca kendi nöbetçisi başlatabilir.');
    }
    if (team.currentShiftId != null) {
      throw const RuleViolation('IK-01',
          'Ekibin yürürlükte bir vardiyası var. Devir teslimle devralmalısın.');
    }
    if (shift.status != ShiftStatus.planned || shift.teamId != team.id) {
      throw const RuleViolation(
          'IK-01', 'Bu vardiya başlatılamaz. Ekranı yenile.');
    }
    return shift.copyWith(status: ShiftStatus.active);
  }

  static void _requireAdmin(AppUser actor) {
    if (!actor.isActive || !actor.isAdmin) {
      throw const RuleViolation(
          'FR-18', 'Vardiyaları yalnızca yönetici planlayabilir.');
    }
  }
}
