// P-4.2 – Vardiya kuralları (IK-01, IK-02)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/shift.dart';
import '../models/team.dart';
import '../rule_violation.dart';
import '../validation/limits.dart';

abstract final class ShiftPolicy {
  static const minDuration = Duration(hours: 1);
  static const maxDuration = Duration(hours: 24);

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
      throw const RuleViolation('IK-02',
          'Bu kişinin aynı saatlerde başka bir vardiyası var.');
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
