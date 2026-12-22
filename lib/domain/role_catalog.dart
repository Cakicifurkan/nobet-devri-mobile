// P-6.3 – `roles` koleksiyonunun ilk içeriği; docs/05, bölüm 3
import 'models/app_user.dart';
import 'models/enums.dart';
import 'policies/access_policy.dart';

abstract final class RoleCatalog {
  static const all = [
    RoleInfo(
      role: UserRole.admin,
      label: 'Yönetici',
      description:
          'Kullanıcıları, ekipleri ve vardiyaları yönetir. Olay üstlenemez.',
      menu: [
        Screens.dashboard,
        Screens.shifts,
        Screens.management,
        Screens.decisions,
        Screens.profile,
      ],
    ),
    RoleInfo(
      role: UserRole.seniorAnalyst,
      label: 'Kıdemli analist',
      description:
          'Nöbet tutar. Reddedilen kalemlerde ve eskalasyonlarda karar verir.',
      menu: [
        Screens.dashboard,
        Screens.incidents,
        Screens.handovers,
        Screens.decisions,
        Screens.profile,
      ],
    ),
    RoleInfo(
      role: UserRole.analyst,
      label: 'Analist',
      description: 'Nöbet tutar, olay açar ve yürütür, vardiya devreder.',
      menu: [
        Screens.dashboard,
        Screens.incidents,
        Screens.handovers,
        Screens.notifications,
        Screens.profile,
      ],
    ),
    RoleInfo(
      role: UserRole.auditor,
      label: 'Denetçi',
      description: 'Her şeyi okur, hiçbir şeyi değiştiremez.',
      menu: [
        Screens.dashboard,
        Screens.incidents,
        Screens.handovers,
        Screens.reports,
        Screens.profile,
      ],
    ),
  ];

  static RoleInfo of(UserRole role) => all.firstWhere((r) => r.role == role);
}
