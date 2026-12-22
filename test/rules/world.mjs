// P-5.2 – Kural testlerinin başlangıç verisi ve yazma işlemleri.
// İşlemler uygulamadan geçmez; istekler Firestore'a doğrudan gönderilir.
import { initializeTestEnvironment } from '@firebase/rules-unit-testing';
import { readFileSync } from 'node:fs';
import {
  arrayUnion, doc, serverTimestamp, setDoc, Timestamp, writeBatch,
} from 'firebase/firestore';

export const reason = 'Özet eksik, hangi sunucunun etkilendiği yazmıyor.';
export const readBack = 'Sabah ilk iş yedekten geri dönüşü doğrulayacağım.';
export const now = serverTimestamp;
export const T0 = Timestamp.fromDate(new Date('2026-12-20T20:00:00Z'));
const hour = (n) => Timestamp.fromMillis(T0.toMillis() + n * 3600e3);

export async function openEnvironment() {
  return initializeTestEnvironment({
    projectId: 'demo-nobet',
    firestore: {
      host: '127.0.0.1', port: 8080,
      rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8'),
    },
  });
}

const person = (name, role, teamId = 't1', status = 'ACTIVE') => ({
  displayName: name, email: `${name}@test`, role, teamId, status,
  themeMode: 'system', createdAt: T0, updatedAt: T0, lastAuditId: null,
});

export const people = {
  admin: person('admin', 'admin', null),
  admin2: person('admin2', 'admin', null),
  denetci: person('denetci', 'auditor', null),
  ali: person('ali', 'analyst'),
  zeynep: person('zeynep', 'analyst'),
  can: person('can', 'analyst'),
  kemal: person('kemal', 'senior_analyst'),
  selin: person('selin', 'senior_analyst'),
  uzak: person('uzak', 'analyst', 't2'),
  uzakkidemli: person('uzakkidemli', 'senior_analyst', 't2'),
  bekleyen: person('bekleyen', null, null, 'PENDING_APPROVAL'),
  pasif: person('pasif', 'analyst', 't1', 'DISABLED'),
};

export const shift = (over = {}) => ({
  teamId: 't1', name: 'Gece', ownerId: 'ali', startsAt: T0, endsAt: hour(8),
  status: 'PLANNED', openIncidentIds: [], handoverId: null, incomingHandoverId: null,
  activatedAt: null, closedAt: null, ...over,
});

const ranks = { LOW: 1, MEDIUM: 2, HIGH: 3, CRITICAL: 4 };
export const incident = (over = {}) => ({
  code: 'OLY-ABC234', teamId: 't1', title: 'Şüpheli oturum',
  description: 'Gece 03.00 civarı art arda deneme.', titleSearch: ['şüp'],
  severity: 'MEDIUM', severityRank: ranks[over.severity ?? 'MEDIUM'],
  status: 'INVESTIGATING', ownerId: 'ali', ownerShiftId: 'gece', activeItemId: null,
  note: {
    summary: 'Oturum denemeleri sürüyor.', nextStep: 'Kayıtları incele.',
    riskAndCondition: 'Deneme 100 olursa hesabı kilitle.',
  },
  noteUpdatedAt: T0, lastActivityAt: T0, handoverCount: 0, lastHandoverAt: null,
  evidenceCount: 0, indicatorCount: 0, assetCount: 0,
  outcome: null, rootCause: null, lessons: null, duplicateOfId: null,
  openedAt: T0, closedAt: null, openedBy: 'ali', closedBy: null, lastAuditId: null,
  ...over,
});

export const item = (iid, over = {}) => ({
  handoverId: 'h1', incidentId: iid, teamId: 't1', incidentTitle: 'Şüpheli oturum',
  severity: 'MEDIUM', status: 'DRAFT', summary: 'Oturum denemeleri sürüyor.',
  nextStep: 'Kayıtları incele.', riskAndCondition: 'Deneme 100 olursa kilitle.',
  readBack: null, rejectReason: null, rejectedBy: null, decision: null,
  decisionReason: null, decidedBy: null, settledBy: null, correctionCount: 0,
  createdAt: T0, updatedAt: T0, lastAuditId: null, ...over,
});

export const handover = (ids, over = {}) => ({
  teamId: 't1', fromShiftId: 'gece', toShiftId: 'sabah', fromUserId: 'ali',
  toUserId: 'zeynep', status: 'DRAFT', generalNote: '',
  pendingItemIds: ids.map((i) => `h1_${i}`), itemCount: ids.length,
  emptyConfirmed: false, createdAt: T0, submittedAt: null, completedAt: null,
  lastAuditId: null, ...over,
});

/** Kuralları atlayarak başlangıç durumunu yazar. */
export async function seed(env, extra = {}) {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const docs = {
      ...Object.fromEntries(Object.entries(people).map(([k, v]) => [`users/${k}`, v])),
      'teams/t1': { name: 'SOC', archived: false, currentShiftId: 'gece', createdAt: T0 },
      'teams/t2': { name: 'Ağ', archived: false, currentShiftId: null, createdAt: T0 },
      'shifts/gece': shift({ status: 'ACTIVE', openIncidentIds: ['i1', 'i2'] }),
      'shifts/sabah': shift({
        name: 'Sabah', ownerId: 'zeynep', startsAt: hour(8), endsAt: hour(16),
      }),
      'incidents/i1': incident(),
      'incidents/i2': incident({ severity: 'CRITICAL' }),
      'playbooks/p1': {
        name: 'Oltalama', description: '', steps: ['Adresi engelle', 'Kişiyi ara'],
        archived: false, runCount: 0, lastRunId: null, updatedBy: 'kemal', updatedAt: T0,
      },
      ...extra,
    };
    for (const [path, data] of Object.entries(docs)) await setDoc(doc(db, path), data);
  });
}

/** Gönderilmiş devir: ali -> zeynep, kalemler PENDING. */
export function submittedWorld(over = {}) {
  const inHandover = (id, more = {}) => incident({ activeItemId: `h1_${id}`, ...more });
  return {
    'shifts/gece': shift({
      status: 'HANDING_OVER', openIncidentIds: ['i1', 'i2'], handoverId: 'h1',
    }),
    'shifts/sabah': shift({
      name: 'Sabah', ownerId: 'zeynep', incomingHandoverId: 'h1',
    }),
    'handovers/h1': handover(['i1', 'i2'], { status: 'SUBMITTED', submittedAt: T0 }),
    'handover_items/h1_i1': item('i1', { status: 'PENDING' }),
    'handover_items/h1_i2': item('i2', { status: 'PENDING', severity: 'CRITICAL' }),
    'incidents/i1': inHandover('i1'),
    'incidents/i2': inHandover('i2', { severity: 'CRITICAL' }),
    ...over,
  };
}

/** Bir reddedilmiş kalemi (i1) ve açık eskalasyonu olan durum. */
export function rejectedWorld(over = {}) {
  return submittedWorld({
    'handover_items/h1_i1': item('i1', {
      status: 'REJECTED', rejectedBy: 'zeynep', rejectReason: reason,
    }),
    'escalations/h1_i1_0': escalation({
      kind: 'HANDOVER_REJECTION', handoverItemId: 'h1_i1', openedBy: 'zeynep',
    }),
    ...over,
  });
}

export const escalation = (over = {}) => ({
  incidentId: 'i1', teamId: 't1', kind: 'MANUAL', handoverItemId: null,
  severityRank: 2, status: 'OPEN', reason, openedBy: 'ali', decision: null,
  decidedBy: null, openedAt: T0, closedAt: null, ...over,
});

export const audit = (actorId, action, targetId, over = {}) => ({
  actorId, action, targetType: 'x', targetId, teamId: 't1', reason, at: now(), ...over,
});

/** Tek işlemde birden çok yazma. set: yeni belge, up: değişiklik, del: silme. */
export async function write(db, ops) {
  const batch = writeBatch(db);
  for (const [kind, path, data] of ops) {
    if (kind === 'set') batch.set(doc(db, path), data);
    if (kind === 'up') batch.update(doc(db, path), data);
    if (kind === 'del') batch.delete(doc(db, path));
  }
  return batch.commit();
}

/** Bir op listesinden yolu verilen yazmayı çıkarır ya da alanlarını değiştirir. */
export const without = (ops, path) => ops.filter((o) => o[1] !== path);
export const patch = (ops, path, data) =>
  ops.map((o) => (o[1] === path ? [o[0], o[1], { ...o[2], ...data }] : o));

// ------------------------------------------------------------- İşlemler

export const startHandover = (ids = ['i1', 'i2'], over = {}) => [
  ['set', 'handovers/h1', handover(ids, { createdAt: now(), ...over })],
  ['up', 'shifts/gece', { status: 'HANDING_OVER', handoverId: 'h1' }],
  ['up', 'shifts/sabah', { incomingHandoverId: 'h1' }],
  ...ids.flatMap((i) => [
    ['set', `handover_items/h1_${i}`, item(i, {
      severity: i === 'i2' ? 'CRITICAL' : 'MEDIUM', createdAt: now(), updatedAt: now(),
    })],
    ['up', `incidents/${i}`, { activeItemId: `h1_${i}` }],
  ]),
];

const custody = (actorId, from, to, iid = 'i1') => ({
  incidentId: iid, teamId: 't1', type: 'TRANSFERRED', evidenceId: null,
  fromUserId: from, toUserId: to, reason: 'Devir', actorId, at: now(),
});
const ownerEvent = (actorId, from, to, iid = 'i1') => ({
  incidentId: iid, teamId: 't1', type: 'OWNER_CHANGED', text: '', fromValue: from,
  toValue: to, actorId, at: now(),
});

export const accept = (iid = 'i1', { by = 'zeynep', text = readBack } = {}) => [
  ['up', `handover_items/h1_${iid}`, {
    status: 'ACCEPTED', readBack: text, updatedAt: now(), lastAuditId: 'a1',
  }],
  ['up', 'handovers/h1', { pendingItemIds: [iid === 'i1' ? 'h1_i2' : 'h1_i1'] }],
  ['up', `incidents/${iid}`, {
    ownerId: by, ownerShiftId: 'sabah', activeItemId: null, handoverCount: 1,
    lastHandoverAt: now(), lastAuditId: 'a1',
  }],
  ['up', 'shifts/gece', { openIncidentIds: [iid === 'i1' ? 'i2' : 'i1'] }],
  ['up', 'shifts/sabah', { openIncidentIds: [iid] }],
  ['set', 'custody_events/a1', custody(by, 'ali', by, iid)],
  ['set', 'incident_events/e1', ownerEvent(by, 'ali', by, iid)],
  ['set', 'audit_logs/a1', audit(by, 'ITEM_ACCEPTED', `h1_${iid}`)],
];

export const reject = (by = 'zeynep', why = reason) => [
  ['up', 'handover_items/h1_i1', {
    status: 'REJECTED', rejectReason: why, rejectedBy: by, updatedAt: now(),
    lastAuditId: 'a1',
  }],
  ['set', 'escalations/h1_i1_0', escalation({
    kind: 'HANDOVER_REJECTION', handoverItemId: 'h1_i1', openedBy: by, openedAt: now(),
  })],
  ['set', 'audit_logs/a1', audit(by, 'ITEM_REJECTED', 'h1_i1')],
];

export const decide = (by, decision) => {
  const back = decision === 'SEND_BACK';
  const to = decision === 'TAKE_OVER' ? by : 'zeynep';
  const common = [
    ['up', 'handover_items/h1_i1', {
      status: back ? 'DRAFT' : 'SETTLED', decision, decisionReason: reason,
      decidedBy: by, settledBy: back ? null : 'DECISION',
      correctionCount: back ? 1 : 0, updatedAt: now(), lastAuditId: 'a1',
    }],
    ['up', 'escalations/h1_i1_0', {
      status: 'DECIDED', decision, decidedBy: by, closedAt: now(),
    }],
    ['set', 'audit_logs/a1', audit(by, 'ITEM_DECIDED', 'h1_i1')],
    ['set', 'notifications/n1', {
      userId: 'ali', type: 'DECISION_MADE', title: 'Karar verildi', route: '/',
      actorId: by, read: false, createdAt: now(),
    }],
  ];
  if (back) return common;
  return [
    ...common,
    ['up', 'handovers/h1', { pendingItemIds: ['h1_i2'] }],
    ['up', 'incidents/i1', {
      ownerId: to, ownerShiftId: decision === 'TAKE_OVER' ? null : 'sabah',
      activeItemId: null, handoverCount: 1, lastHandoverAt: now(), lastAuditId: 'a1',
    }],
    ['up', 'shifts/gece', { openIncidentIds: ['i2'] }],
    ...(decision === 'TAKE_OVER' ? []
      : [['up', 'shifts/sabah', { openIncidentIds: ['i1'] }]]),
    ['set', 'custody_events/a1', custody(by, 'ali', to)],
    ['set', 'incident_events/e1', ownerEvent(by, 'ali', to)],
  ];
};

export const completedWorld = () => submittedWorld({
  'shifts/gece': shift({ status: 'HANDING_OVER', handoverId: 'h1' }),
  'handovers/h1': handover([], { status: 'SUBMITTED', itemCount: 2, submittedAt: T0 }),
});
export const complete = (over = {}) => [
  ['up', 'handovers/h1', {
    status: 'COMPLETED', emptyConfirmed: false, completedAt: now(), lastAuditId: 'a1',
    ...over,
  }],
  ['up', 'shifts/gece', { status: 'CLOSED', closedAt: now() }],
  ['up', 'shifts/sabah', { status: 'ACTIVE', activatedAt: now() }],
  ['up', 'teams/t1', { currentShiftId: 'sabah' }],
  ['set', 'audit_logs/a1', audit('zeynep', 'HANDOVER_COMPLETED', 'h1')],
];

export const assign = (by, to, toShift) => [
  ['up', 'incidents/i1', {
    ownerId: to, ownerShiftId: toShift, lastActivityAt: now(), lastAuditId: 'a1',
  }],
  ['up', 'shifts/gece', { openIncidentIds: ['i2'] }],
  ['set', 'custody_events/a1', custody(by, 'ali', to)],
  ['set', 'audit_logs/a1', audit(by, 'INCIDENT_ASSIGNED', 'i1')],
];

export const close = (by, iid = 'i1', over = {}) => [
  ['up', `incidents/${iid}`, {
    status: 'CLOSED', outcome: 'TRUE_POSITIVE', rootCause: 'Zayıf parola kullanılmış.',
    lessons: 'Çok adımlı doğrulama zorunlu.', duplicateOfId: null, closedAt: now(),
    closedBy: by, ownerShiftId: null, activeItemId: null, lastActivityAt: now(),
    lastAuditId: 'a1', ...over,
  }],
  ['up', 'shifts/gece', { openIncidentIds: [iid === 'i1' ? 'i2' : 'i1'] }],
  ['set', 'incident_events/e1', {
    incidentId: iid, teamId: 't1', type: 'CLOSED', text: '', fromValue: null,
    toValue: null, actorId: by, at: now(),
  }],
  ['set', 'audit_logs/a1', audit(by, 'INCIDENT_CLOSED', iid)],
];

export const evidence = (over = {}) => ({
  incidentId: 'i1', teamId: 't1', name: 'auth.log', type: 'LOG', description: '',
  sourceLocation: 'srv-web-01', sha256: 'ab'.repeat(32), collectedAt: T0,
  collectedBy: 'ali', voided: false, voidReason: null, voidedBy: null,
  createdAt: now(), lastAuditId: null, ...over,
});
export const addEvidence = (over = {}) => [
  ['set', 'evidence/k1', evidence(over)],
  ['up', 'incidents/i1', { evidenceCount: 1, lastActivityAt: now() }],
  ['set', 'custody_events/c1', {
    incidentId: 'i1', teamId: 't1', type: 'COLLECTED', evidenceId: 'k1',
    fromUserId: null, toUserId: 'ali', reason: 'Kanıt alındı', actorId: 'ali', at: now(),
  }],
];
export const voidEvidence = (by = 'ali') => [
  ['up', 'evidence/k1', {
    voided: true, voidReason: reason, voidedBy: by, lastAuditId: 'a1',
  }],
  ['set', 'custody_events/a1', {
    incidentId: 'i1', teamId: 't1', type: 'VOIDED', evidenceId: 'k1',
    fromUserId: null, toUserId: null, reason, actorId: by, at: now(),
  }],
  ['set', 'audit_logs/a1', audit(by, 'EVIDENCE_VOIDED', 'k1')],
];
export { arrayUnion };
