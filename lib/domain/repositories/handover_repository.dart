// P-6.1
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/handover.dart';
import '../models/handover_item.dart';

abstract interface class HandoverRepository {
  Stream<List<Handover>> watchHandovers({String? teamId, required int limit});
  Stream<Handover?> watchHandover(String id);
  Stream<List<HandoverItem>> watchItems(Handover handover);
  Stream<List<HandoverItem>> watchItemsOfIncident(
      String teamId, String incidentId);

  /// Devri başlatır ve kimliğini döndürür. Ardıl vardiya yoksa yöneticilere
  /// bildirim gönderir ve SD-06 ihlali fırlatır.
  Future<String> start(AppUser actor);
  Future<void> saveGeneralNote(AppUser actor, String handoverId, String note);
  Future<void> submit(AppUser actor, String handoverId, String generalNote);
  Future<void> submitItem(AppUser actor, HandoverItem item);
  Future<void> cancel(AppUser actor, String handoverId);

  Future<void> accept(AppUser actor, HandoverItem item, String readBack);
  Future<void> reject(AppUser actor, HandoverItem item, String reason);
  Future<void> decide(AppUser actor, HandoverItem item,
      HandoverDecision decision, String reason);
  Future<void> changeIncoming(
      AppUser actor, String handoverId, AppUser newIncoming, String reason);
  Future<void> complete(AppUser actor, String handoverId,
      {required bool confirmEmpty});
}
