// P-3.1 – "code", veritabanında saklanan değerdir.
enum UserRole {
  admin('admin'),
  seniorAnalyst('senior_analyst'),
  analyst('analyst'),
  auditor('auditor');

  const UserRole(this.code);
  final String code;
}

enum UserStatus {
  pendingApproval('PENDING_APPROVAL'),
  active('ACTIVE'),
  disabled('DISABLED');

  const UserStatus(this.code);
  final String code;
}

enum Severity {
  low('LOW', 1),
  medium('MEDIUM', 2),
  high('HIGH', 3),
  critical('CRITICAL', 4);

  const Severity(this.code, this.rank);
  final String code;
  final int rank;

  /// IK-05 ve IK-08: ek bilgi ve geri okuma yalnızca bu önemlerde istenir.
  bool get needsReadBack => rank >= high.rank;
}

enum ShiftStatus {
  planned('PLANNED'),
  active('ACTIVE'),
  handingOver('HANDING_OVER'),
  closed('CLOSED');

  const ShiftStatus(this.code);
  final String code;
}

enum HandoverStatus {
  draft('DRAFT'),
  submitted('SUBMITTED'),
  completed('COMPLETED'),
  cancelled('CANCELLED');

  const HandoverStatus(this.code);
  final String code;

  bool get isFinal => this == completed || this == cancelled;
}

enum HandoverItemStatus {
  draft('DRAFT'),
  pending('PENDING'),
  accepted('ACCEPTED'),
  rejected('REJECTED'),
  settled('SETTLED');

  const HandoverItemStatus(this.code);
  final String code;

  bool get isFinal => this == accepted || this == settled;
}

enum HandoverDecision {
  assignToIncoming('ASSIGN_TO_INCOMING'),
  takeOver('TAKE_OVER'),
  sendBack('SEND_BACK');

  const HandoverDecision(this.code);
  final String code;
}

enum IncidentStatus {
  open('OPEN'),
  investigating('INVESTIGATING'),
  contained('CONTAINED'),
  resolved('RESOLVED'),
  closed('CLOSED');

  const IncidentStatus(this.code);
  final String code;

  bool get isOpen => this != closed;
}
