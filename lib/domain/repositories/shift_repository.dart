// P-6.1
import '../models/app_user.dart';
import '../models/enums.dart';
import '../models/shift.dart';

abstract interface class ShiftRepository {
  /// [teamId] boşsa bütün ekipler (admin, denetçi).
  Stream<List<Shift>> watchShifts(
      {String? teamId, ShiftStatus? status, required int limit});
  Stream<Shift?> watchShift(String id);

  /// Ekibin yürürlükteki vardiyası.
  Stream<Shift?> watchCurrent(String teamId);

  /// Planlanmış, en erken başlayan vardiya.
  Stream<Shift?> watchNext(String teamId);

  Future<void> plan(AppUser actor, Shift plan);
  Future<void> edit(AppUser actor, Shift plan);
  Future<void> remove(AppUser actor, Shift shift);
  Future<void> startFirst(AppUser actor, Shift shift);
}
