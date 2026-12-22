// P-6.1
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/shift.dart';

abstract interface class ShiftRepository {
  /// [teamId] boşsa bütün ekipler (admin, denetçi). [from] ve [before]
  /// başlangıç zamanını sınırlar; [past] ise en yeni, değilse en yakın önce.
  Stream<List<Shift>> watchShifts(
      {String? teamId,
      ShiftStatus? status,
      DateTime? from,
      DateTime? before,
      bool past = false,
      required int limit});
  Stream<Shift?> watchShift(String id);

  /// Ekibin yürürlükteki vardiyası.
  Stream<Shift?> watchCurrent(String teamId);

  /// Planlanmış ve süresi geçmemiş yakın vardiyalar, başlangıç sırasıyla.
  /// Sıradakini ShiftPolicy.nextFor seçer.
  Stream<List<Shift>> watchUpcoming(String teamId);

  /// Verilen vardiyaların hepsini kaydeder; biri uygun değilse hiçbirini.
  Future<void> plan(AppUser actor, List<Shift> plans);
  Future<void> edit(AppUser actor, Shift plan);
  Future<void> remove(AppUser actor, List<Shift> shifts);

  /// FR-84: aynı kişinin, aynı adlı, bu vardiya dahil sonraki planları.
  Future<List<Shift>> following(Shift shift);
  Future<void> startFirst(AppUser actor, Shift shift);
}
