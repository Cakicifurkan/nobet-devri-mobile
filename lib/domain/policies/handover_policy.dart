// P-3.3, P-4.3 – Devir teslim kuralları (IK-04 – IK-16)
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/handover.dart';
import '../models/handover_item.dart';
import '../models/handover_note.dart';
import '../models/incident.dart';
import '../models/shift.dart';
import '../rule_violation.dart';
import '../validation/limits.dart';

/// Başlatılan ya da gönderilen devrin tamamı.
class HandoverDraft {
  HandoverDraft({
    required this.handover,
    required Iterable<HandoverItem> items,
    required this.fromShift,
  }) : items = List.unmodifiable(items);

  final Handover handover;
  final List<HandoverItem> items;
  final Shift fromShift;
}

/// Tek kalem üzerindeki işlemin sonucu.
class HandoverStep {
  const HandoverStep({
    required this.handover,
    required this.item,
    this.newOwnerId,
  });

  final Handover handover;
  final HandoverItem item;

  /// Doluysa olayın sorumlusu ve kanıtların zilyedi bu kişi olur (IK-13, IK-21).
  /// Boşsa sorumluluk değişmez.
  final String? newOwnerId;
}

/// Tamamlanan devirde birlikte yazılması gereken durum (IK-15).
class HandoverCompletion {
  const HandoverCompletion({
    required this.handover,
    required this.fromShift,
    required this.toShift,
  });

  final Handover handover;
  final Shift fromShift;
  final Shift toShift;

  String get currentShiftId => toShift.id;
}

/// Durum tutmaz: güncel durumu alır, yenisini döndürür ya da [RuleViolation]
/// fırlatır. Girdileri değiştirmez.
abstract final class HandoverPolicy {
  static HandoverDraft start({
    required AppUser actor,
    required String handoverId,
    required Shift current,
    required Shift? next,
    required List<Incident> openIncidents,
  }) {
    _requireActive(actor);
    if (current.ownerId != actor.uid) {
      throw const RuleViolation(
          'IK-02', 'Devri yalnızca vardiyanın nöbetçisi başlatabilir.');
    }
    if (current.status != ShiftStatus.active) {
      throw const RuleViolation(
          'IK-01', 'Bu vardiya için devir başlatılamaz. Ekranı yenile.');
    }
    if (next == null ||
        next.status != ShiftStatus.planned ||
        next.teamId != current.teamId) {
      throw const RuleViolation('SD-06',
          'Sonraki vardiya planlanmamış. Yöneticiden planlamasını iste.');
    }
    if (next.ownerId == actor.uid) {
      throw const RuleViolation(
          'IK-06', 'Vardiyanı kendine devredemezsin. Sonraki nöbetçi başka biri olmalı.');
    }

    final given = openIncidents.map((i) => i.id).toSet();
    final expected = current.openIncidentIds.toSet();
    final sameIncidents = given.length == openIncidents.length &&
        given.length == expected.length &&
        given.containsAll(expected);
    final allMine = openIncidents.every((i) =>
        i.status.isOpen && i.ownerId == actor.uid && i.teamId == current.teamId);
    if (!sameIncidents || !allMine) {
      throw const RuleViolation('IK-04',
          'Sorumluluğundaki her açık olay devirde olmalı. Ekranı yenileyip yeniden başlat.');
    }

    final items = [for (final i in openIncidents) _draftItem(handoverId, i)]
      ..sort((a, b) => b.severity.rank.compareTo(a.severity.rank));
    return HandoverDraft(
      handover: Handover(
        id: handoverId,
        teamId: current.teamId,
        fromShiftId: current.id,
        toShiftId: next.id,
        fromUserId: actor.uid,
        toUserId: next.ownerId,
        status: HandoverStatus.draft,
        // Vardiyadaki sırayla: firestore.rules iki listeyi birebir karşılaştırır.
        pendingItemIds: current.openIncidentIds
            .map((id) => HandoverItem.idFor(handoverId, id)),
        itemCount: items.length,
      ),
      items: items,
      fromShift: current.copyWith(status: ShiftStatus.handingOver),
    );
  }

  static HandoverItem editItem({
    required AppUser actor,
    required Handover handover,
    required HandoverItem item,
    required HandoverNote note,
  }) {
    _requireOutgoing(actor, handover);
    _requireOpen(handover, item);
    if (item.status != HandoverItemStatus.draft) {
      throw const RuleViolation(
          'IK-16', 'Gönderilmiş kalem değiştirilemez.');
    }
    return item.copyWith(note: note);
  }

  static HandoverDraft submit({
    required AppUser actor,
    required Handover handover,
    required List<HandoverItem> items,
    required Shift fromShift,
  }) {
    _requireOutgoing(actor, handover);
    if (handover.status != HandoverStatus.draft) {
      throw const RuleViolation('IK-16', 'Bu devir zaten gönderildi.');
    }
    if (!Limits.generalNote.accepts(handover.generalNote)) {
      throw const RuleViolation(
          'IK-05', 'Genel not 1000 karakteri geçemez.');
    }
    _requireAllItems(handover, items);

    final open = items.where((i) => !i.status.isFinal).toList();
    final missing = open.where((i) => !i.isComplete).length;
    if (missing > 0) {
      throw RuleViolation('IK-05',
          '$missing kalemde zorunlu alan eksik. Tamamlayıp yeniden gönder.');
    }
    return HandoverDraft(
      handover: handover.copyWith(status: HandoverStatus.submitted),
      items: [
        for (final i in items)
          i.status.isFinal ? i : i.copyWith(status: HandoverItemStatus.pending),
      ],
      fromShift: fromShift,
    );
  }

  /// Gönderilmiş devirde sonradan eklenen ya da düzeltmeye dönen kalemi iletir.
  static HandoverStep submitItem({
    required AppUser actor,
    required Handover handover,
    required HandoverItem item,
  }) {
    _requireOutgoing(actor, handover);
    _requireSubmitted(handover);
    _requireOpen(handover, item);
    if (item.status != HandoverItemStatus.draft) {
      throw const RuleViolation('IK-16', 'Bu kalem zaten gönderildi.');
    }
    if (!item.isComplete) {
      throw const RuleViolation(
          'IK-05', 'Kalemde zorunlu alan eksik. Tamamlayıp yeniden gönder.');
    }
    return HandoverStep(
      handover: handover,
      item: item.copyWith(status: HandoverItemStatus.pending),
    );
  }

  static HandoverDraft cancel({
    required AppUser actor,
    required Handover handover,
    required List<HandoverItem> items,
    required Shift fromShift,
  }) {
    _requireOutgoing(actor, handover);
    if (handover.status != HandoverStatus.draft) {
      throw const RuleViolation(
          'IK-16', 'Yalnızca gönderilmemiş devir iptal edilebilir.');
    }
    return HandoverDraft(
      handover: handover.copyWith(
          status: HandoverStatus.cancelled, pendingItemIds: const []),
      items: items,
      fromShift: fromShift.copyWith(status: ShiftStatus.active),
    );
  }

  /// SD-02: devir sürerken açılan olay, giden nöbetçinin taslak kalemi olur.
  static HandoverStep addIncident({
    required AppUser actor,
    required Handover handover,
    required Incident incident,
  }) {
    _requireOutgoing(actor, handover);
    _requireNotFinal(handover);
    if (incident.ownerId != handover.fromUserId ||
        incident.teamId != handover.teamId ||
        !incident.status.isOpen) {
      throw const RuleViolation(
          'IK-04', 'Yalnızca kendi sorumluluğundaki açık olay eklenebilir.');
    }
    final item = _draftItem(handover.id, incident);
    if (handover.pendingItemIds.contains(item.id)) {
      throw const RuleViolation('IK-04', 'Bu olay devirde zaten var.');
    }
    return HandoverStep(
      handover: handover.copyWith(
        pendingItemIds: [...handover.pendingItemIds, item.id],
        itemCount: handover.itemCount + 1,
      ),
      item: item,
    );
  }

  static HandoverStep accept({
    required AppUser actor,
    required Handover handover,
    required HandoverItem item,
    String readBack = '',
  }) {
    _requireIncoming(actor, handover);
    _requireSubmitted(handover);
    _requirePending(handover, item);
    final text = readBack.trim();
    if (item.severity.needsReadBack && !Limits.readBack.accepts(text)) {
      throw const RuleViolation('IK-08',
          'Sıradaki adımı kendi cümlenle yaz (10-300 karakter).');
    }
    return HandoverStep(
      handover: _without(handover, item),
      item: item.copyWith(
        status: HandoverItemStatus.accepted,
        readBack: text.isEmpty ? null : text,
      ),
      newOwnerId: actor.uid,
    );
  }

  static HandoverStep reject({
    required AppUser actor,
    required Handover handover,
    required HandoverItem item,
    required String reason,
  }) {
    _requireIncoming(actor, handover);
    _requireSubmitted(handover);
    _requirePending(handover, item);
    _requireReason('IK-09', reason);
    return HandoverStep(
      handover: handover,
      item: item.copyWith(
        status: HandoverItemStatus.rejected,
        rejectReason: reason.trim(),
        rejectedBy: actor.uid,
      ),
    );
  }

  static HandoverStep decide({
    required AppUser actor,
    required Handover handover,
    required HandoverItem item,
    required HandoverDecision decision,
    required String reason,
  }) {
    _requireActive(actor);
    final isSenior = actor.role == UserRole.seniorAnalyst &&
        actor.teamId == handover.teamId;
    final isAdmin = actor.role == UserRole.admin;
    if (!isSenior && !isAdmin) {
      throw const RuleViolation(
          'IK-10', 'Bu kararı yalnızca kıdemli analist ya da yönetici verebilir.');
    }
    if (actor.uid == handover.fromUserId ||
        actor.uid == handover.toUserId ||
        actor.uid == item.rejectedBy) {
      throw const RuleViolation('IK-12',
          'Bu devrin taraflarından birisin. Kararı başka bir kıdemli analist ya da yönetici vermeli.');
    }
    _requireSubmitted(handover);
    _requireOpen(handover, item);
    if (item.status != HandoverItemStatus.rejected) {
      throw const RuleViolation(
          'IK-10', 'Yalnızca reddedilmiş kalemde karar verilebilir.');
    }
    _requireReason('IK-10', reason);

    final decided = item.copyWith(
      decision: decision,
      decisionReason: reason.trim(),
      decidedBy: actor.uid,
    );
    switch (decision) {
      case HandoverDecision.assignToIncoming:
        return HandoverStep(
          handover: _without(handover, item),
          item: decided.copyWith(status: HandoverItemStatus.settled),
          newOwnerId: handover.toUserId,
        );
      case HandoverDecision.takeOver:
        if (!isSenior) {
          throw const RuleViolation('IK-10',
              'Yönetici olay üstlenemez. Gelen nöbetçiye ata ya da düzeltmeye gönder.');
        }
        return HandoverStep(
          handover: _without(handover, item),
          item: decided.copyWith(status: HandoverItemStatus.settled),
          newOwnerId: actor.uid,
        );
      case HandoverDecision.sendBack:
        if (item.correctionCount > 0) {
          throw const RuleViolation('IK-11',
              'Bu kalem bir kez düzeltmeye gönderildi. Başka bir karar seç.');
        }
        return HandoverStep(
          handover: handover,
          item: decided.copyWith(
            status: HandoverItemStatus.draft,
            correctionCount: item.correctionCount + 1,
          ),
        );
    }
  }

  /// SD-03: olay kapandı, kalemin sonuçlanmasını beklemeye gerek kalmadı.
  static HandoverStep settleClosedIncident({
    required Handover handover,
    required HandoverItem item,
    required Incident incident,
  }) {
    _requireNotFinal(handover);
    _requireOpen(handover, item);
    if (incident.id != item.incidentId || incident.status.isOpen) {
      throw const RuleViolation(
          'SD-03', 'Olay kapanmadan kalem sonuçlandırılamaz.');
    }
    return HandoverStep(
      handover: _without(handover, item),
      item: item.copyWith(status: HandoverItemStatus.settled),
    );
  }

  /// SD-27: devir sürerken olayın önemi değişti. Gönderilmiş kalem yeni öneme
  /// göre eksik kaldıysa giden nöbetçi tamamlasın diye taslağa döner.
  static HandoverItem syncSeverity(HandoverItem item, Severity severity) {
    if (item.status.isFinal) return item;
    final updated = item.copyWith(severity: severity);
    final mustReturn =
        item.status == HandoverItemStatus.pending && !updated.isComplete;
    return mustReturn
        ? updated.copyWith(status: HandoverItemStatus.draft)
        : updated;
  }

  /// SD-04 ve SD-05: gelmeyen ya da devam edemeyen nöbetçi değiştirilir.
  static HandoverCompletion changeIncoming({
    required AppUser actor,
    required Handover handover,
    required Shift fromShift,
    required Shift toShift,
    required AppUser newIncoming,
    required String reason,
  }) {
    _requireActive(actor);
    if (actor.role != UserRole.admin) {
      throw const RuleViolation(
          'SD-04', 'Gelen nöbetçiyi yalnızca yönetici değiştirebilir.');
    }
    _requireNotFinal(handover);
    _requireReason('SD-04', reason);
    if (newIncoming.uid == handover.fromUserId) {
      throw const RuleViolation(
          'IK-06', 'Giden ve gelen nöbetçi aynı kişi olamaz.');
    }
    final canStandWatch = newIncoming.isActive &&
        newIncoming.teamId == handover.teamId &&
        newIncoming.standsWatch;
    if (!canStandWatch) {
      throw const RuleViolation('IK-02',
          'Seçilen kişi bu ekipte nöbet tutamıyor. Ekipten etkin bir analist seç.');
    }
    return HandoverCompletion(
      handover: handover.copyWith(toUserId: newIncoming.uid),
      fromShift: fromShift,
      // Önceki kişinin kabul ettiği olaylar onda kalır (SD-05); yeni nöbetçinin
      // listesine sayılmaz.
      toShift: toShift.copyWith(
          ownerId: newIncoming.uid, openIncidentIds: const []),
    );
  }

  static HandoverCompletion complete({
    required AppUser actor,
    required Handover handover,
    required Shift fromShift,
    required Shift toShift,
    bool confirmEmpty = false,
  }) {
    _requireIncoming(actor, handover);
    _requireSubmitted(handover);
    if (handover.pendingItemIds.isNotEmpty) {
      throw RuleViolation('IK-14',
          '${handover.pendingItemIds.length} kalem sonuçlanmadı. Hepsi sonuçlanmadan vardiya devralınamaz.');
    }
    if (handover.itemCount == 0 && !confirmEmpty) {
      throw const RuleViolation('SD-01',
          'Devredilecek açık olay olmadığını onaylaman gerekiyor.');
    }
    final shiftsMatch = fromShift.id == handover.fromShiftId &&
        toShift.id == handover.toShiftId &&
        fromShift.status == ShiftStatus.handingOver &&
        toShift.status == ShiftStatus.planned;
    if (!shiftsMatch) {
      throw const RuleViolation(
          'IK-15', 'Vardiyaların durumu değişmiş. Ekranı yenile.');
    }
    return HandoverCompletion(
      handover: handover.copyWith(
        status: HandoverStatus.completed,
        emptyConfirmed: handover.itemCount == 0,
      ),
      fromShift: fromShift.copyWith(status: ShiftStatus.closed),
      toShift: toShift.copyWith(status: ShiftStatus.active),
    );
  }

  // ---------------------------------------------------------------------------

  static HandoverItem _draftItem(String handoverId, Incident incident) {
    return HandoverItem(
      handoverId: handoverId,
      incidentId: incident.id,
      incidentTitle: incident.title,
      severity: incident.severity,
      status: HandoverItemStatus.draft,
      note: incident.note,
    );
  }

  static Handover _without(Handover handover, HandoverItem item) {
    return handover.copyWith(
      pendingItemIds: handover.pendingItemIds.where((id) => id != item.id),
    );
  }

  static void _requireActive(AppUser actor) {
    if (!actor.isActive) {
      throw const RuleViolation('SD-21', 'Hesabın etkin değil.');
    }
  }

  static void _requireOutgoing(AppUser actor, Handover handover) {
    _requireActive(actor);
    if (actor.uid != handover.fromUserId) {
      throw const RuleViolation(
          'IK-13', 'Bu işlemi yalnızca giden nöbetçi yapabilir.');
    }
  }

  static void _requireIncoming(AppUser actor, Handover handover) {
    _requireActive(actor);
    if (actor.uid != handover.toUserId) {
      throw const RuleViolation(
          'IK-07', 'Bu işlemi yalnızca gelen nöbetçi yapabilir.');
    }
  }

  static void _requireNotFinal(Handover handover) {
    if (handover.status.isFinal) {
      throw const RuleViolation(
          'IK-16', 'Bu devir kapandı, artık değiştirilemez.');
    }
  }

  static void _requireSubmitted(Handover handover) {
    _requireNotFinal(handover);
    if (handover.status != HandoverStatus.submitted) {
      throw const RuleViolation('IK-05', 'Devir henüz gönderilmedi.');
    }
  }

  /// Kalem bu devire ait ve sonuçlanmamış olmalı.
  static void _requireOpen(Handover handover, HandoverItem item) {
    _requireNotFinal(handover);
    if (item.status.isFinal || !handover.pendingItemIds.contains(item.id)) {
      throw const RuleViolation('IK-16', 'Bu kalem az önce sonuçlandı.');
    }
  }

  static void _requirePending(Handover handover, HandoverItem item) {
    _requireOpen(handover, item);
    if (item.status != HandoverItemStatus.pending) {
      throw const RuleViolation(
          'IK-07', 'Bu kalem şu an kabul ya da ret beklemiyor.');
    }
  }

  static void _requireAllItems(Handover handover, List<HandoverItem> items) {
    final open =
        items.where((i) => !i.status.isFinal).map((i) => i.id).toSet();
    final pending = handover.pendingItemIds.toSet();
    if (open.length != pending.length || !open.containsAll(pending)) {
      throw const RuleViolation(
          'IK-04', 'Devirdeki kalemler eksik geldi. Ekranı yenile.');
    }
  }

  static void _requireReason(String rule, String reason) {
    if (!Limits.reason.accepts(reason)) {
      throw RuleViolation(
          rule, 'Gerekçe 20 ile 500 karakter arasında olmalı.');
    }
  }
}
