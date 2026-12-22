// P-3.1, P-4.1 – "code", veritabanında saklanan değerdir.
abstract interface class Coded {
  String get code;
}

/// Bilinmeyen kod sessizce geçilmez: veri ile uygulama uyuşmuyor demektir.
T fromCode<T extends Coded>(List<T> values, String code) => values.firstWhere(
      (v) => v.code == code,
      orElse: () => throw FormatException('Bilinmeyen değer: $code'),
    );

enum UserRole implements Coded {
  admin('admin'),
  seniorAnalyst('senior_analyst'),
  analyst('analyst'),
  auditor('auditor');

  const UserRole(this.code);
  @override
  final String code;

  /// Nöbet tutabilen ve bir ekibe bağlı olan roller.
  bool get standsWatch => this == analyst || this == seniorAnalyst;
}

enum UserStatus implements Coded {
  pendingApproval('PENDING_APPROVAL'),
  active('ACTIVE'),
  disabled('DISABLED');

  const UserStatus(this.code);
  @override
  final String code;
}

enum Severity implements Coded {
  low('LOW', 1),
  medium('MEDIUM', 2),
  high('HIGH', 3),
  critical('CRITICAL', 4);

  const Severity(this.code, this.rank);
  @override
  final String code;
  final int rank;

  /// IK-05 ve IK-08: ek bilgi ve geri okuma yalnızca bu önemlerde istenir.
  bool get needsReadBack => rank >= high.rank;
}

enum ShiftStatus implements Coded {
  planned('PLANNED'),
  active('ACTIVE'),
  handingOver('HANDING_OVER'),
  closed('CLOSED');

  const ShiftStatus(this.code);
  @override
  final String code;
}

enum HandoverStatus implements Coded {
  draft('DRAFT'),
  submitted('SUBMITTED'),
  completed('COMPLETED'),
  cancelled('CANCELLED');

  const HandoverStatus(this.code);
  @override
  final String code;

  bool get isFinal => this == completed || this == cancelled;
}

enum HandoverItemStatus implements Coded {
  draft('DRAFT'),
  pending('PENDING'),
  accepted('ACCEPTED'),
  rejected('REJECTED'),
  settled('SETTLED');

  const HandoverItemStatus(this.code);
  @override
  final String code;

  bool get isFinal => this == accepted || this == settled;
}

enum HandoverDecision implements Coded {
  assignToIncoming('ASSIGN_TO_INCOMING'),
  takeOver('TAKE_OVER'),
  sendBack('SEND_BACK');

  const HandoverDecision(this.code);
  @override
  final String code;
}

enum IncidentStatus implements Coded {
  open('OPEN'),
  investigating('INVESTIGATING'),
  contained('CONTAINED'),
  resolved('RESOLVED'),
  closed('CLOSED');

  const IncidentStatus(this.code);
  @override
  final String code;

  bool get isOpen => this != closed;
}

enum IncidentOutcome implements Coded {
  truePositive('TRUE_POSITIVE'),
  falsePositive('FALSE_POSITIVE'),
  duplicate('DUPLICATE'),
  benign('BENIGN');

  const IncidentOutcome(this.code);
  @override
  final String code;
}

enum IncidentEventType implements Coded {
  comment('COMMENT'),
  opened('OPENED'),
  statusChanged('STATUS_CHANGED'),
  severityChanged('SEVERITY_CHANGED'),
  ownerChanged('OWNER_CHANGED'),
  evidenceAdded('EVIDENCE_ADDED'),
  evidenceVoided('EVIDENCE_VOIDED'),
  closed('CLOSED'),
  reopened('REOPENED');

  const IncidentEventType(this.code);
  @override
  final String code;
}

enum EvidenceType implements Coded {
  file('FILE'),
  diskImage('DISK_IMAGE'),
  log('LOG'),
  screenshot('SCREENSHOT'),
  networkCapture('NETWORK_CAPTURE'),
  other('OTHER');

  const EvidenceType(this.code);
  @override
  final String code;
}

enum CustodyType implements Coded {
  collected('COLLECTED'),
  transferred('TRANSFERRED'),
  hashVerified('HASH_VERIFIED'),
  hashMismatch('HASH_MISMATCH'),
  voided('VOIDED');

  const CustodyType(this.code);
  @override
  final String code;
}

enum AssetType implements Coded {
  server('SERVER'),
  workstation('WORKSTATION'),
  network('NETWORK'),
  account('ACCOUNT'),
  application('APPLICATION');

  const AssetType(this.code);
  @override
  final String code;
}

enum Criticality implements Coded {
  low('LOW'),
  medium('MEDIUM'),
  high('HIGH');

  const Criticality(this.code);
  @override
  final String code;
}

enum IndicatorType implements Coded {
  ipv4('IPV4'),
  ipv6('IPV6'),
  domain('DOMAIN'),
  url('URL'),
  md5('MD5'),
  sha1('SHA1'),
  sha256('SHA256');

  const IndicatorType(this.code);
  @override
  final String code;
}

enum EscalationKind implements Coded {
  manual('MANUAL'),
  handoverRejection('HANDOVER_REJECTION');

  const EscalationKind(this.code);
  @override
  final String code;
}

enum EscalationStatus implements Coded {
  open('OPEN'),
  decided('DECIDED'),
  withdrawn('WITHDRAWN');

  const EscalationStatus(this.code);
  @override
  final String code;
}

enum RunStatus implements Coded {
  running('RUNNING'),
  completed('COMPLETED'),
  aborted('ABORTED');

  const RunStatus(this.code);
  @override
  final String code;
}

enum StepState implements Coded {
  todo('TODO'),
  done('DONE'),
  skipped('SKIPPED');

  const StepState(this.code);
  @override
  final String code;
}

enum NotificationType implements Coded {
  handoverSubmitted('HANDOVER_SUBMITTED'),
  itemRejected('ITEM_REJECTED'),
  decisionMade('DECISION_MADE'),
  escalationOpened('ESCALATION_OPENED'),
  incidentAssigned('INCIDENT_ASSIGNED'),
  shiftAssigned('SHIFT_ASSIGNED'),
  accountApproved('ACCOUNT_APPROVED'),
  nextShiftMissing('NEXT_SHIFT_MISSING');

  const NotificationType(this.code);
  @override
  final String code;
}

/// IK-25: denetim kaydı yazılmadan yapılamayan işlemler.
enum AuditAction implements Coded {
  itemAccepted('ITEM_ACCEPTED'),
  itemRejected('ITEM_REJECTED'),
  itemDecided('ITEM_DECIDED'),
  handoverCompleted('HANDOVER_COMPLETED'),
  incomingChanged('INCOMING_CHANGED'),
  incidentClosed('INCIDENT_CLOSED'),
  incidentReopened('INCIDENT_REOPENED'),
  severityLowered('SEVERITY_LOWERED'),
  incidentAssigned('INCIDENT_ASSIGNED'),
  evidenceVoided('EVIDENCE_VOIDED'),
  roleChanged('ROLE_CHANGED'),
  teamChanged('TEAM_CHANGED'),
  statusChanged('STATUS_CHANGED');

  const AuditAction(this.code);
  @override
  final String code;
}

enum ThemePreference implements Coded {
  system('system'),
  light('light'),
  dark('dark');

  const ThemePreference(this.code);
  @override
  final String code;
}
