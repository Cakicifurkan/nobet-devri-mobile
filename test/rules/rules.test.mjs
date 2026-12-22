// P-5.2 – docs/02 bölüm 5 (yetki matrisi), bölüm 8 (tehditler) ve IK kuralları
import { assertFails, assertSucceeds } from '@firebase/rules-unit-testing';
import { after, before, beforeEach, describe, test } from 'node:test';
import {
  collection, deleteDoc, doc, getDoc, getDocs, query, setDoc, updateDoc, where,
} from 'firebase/firestore';
import * as w from './world.mjs';

let env;
before(async () => { env = await w.openEnvironment(); });
after(async () => { await env.cleanup(); });
beforeEach(async () => { await w.seed(env); });

const as = (uid) =>
  env.authenticatedContext(uid, { email: `${uid}@test` }).firestore();
const ok = (uid, ops) => assertSucceeds(w.write(as(uid), ops));
const no = (uid, ops) => assertFails(w.write(as(uid), ops));
const read = (uid, path) => getDoc(doc(as(uid), path));

describe('Hesap', () => {
  const fresh = (over = {}) => ({
    displayName: 'Yeni Kişi', email: 'yeni@test', role: null, teamId: null,
    status: 'PENDING_APPROVAL', themeMode: 'system', createdAt: w.now(),
    updatedAt: w.now(), lastAuditId: null, ...over,
  });

  test('AC-5.1 kayıt rolsüz ve onay bekleyen hesap açar (FR-01)', async () => {
    await no('yeni', [['set', 'users/yeni', fresh({ role: 'admin' })]]);
    await no('yeni', [['set', 'users/yeni', fresh({ status: 'ACTIVE' })]]);
    await no('yeni', [['set', 'users/yeni', fresh({ email: 'baska@test' })]]);
    await no('yeni', [['set', 'users/baska', fresh()]]);
    await ok('yeni', [['set', 'users/yeni', fresh()]]);
  });

  test('TH-01 kişi kendi rolünü, ekibini, durumunu değiştiremez (IK-26)', async () => {
    for (const uid of ['ali', 'admin']) {
      const other = uid === 'admin' ? 'auditor' : 'admin';
      await no(uid, [['up', `users/${uid}`, { role: other, updatedAt: w.now() }]]);
      await no(uid, [['up', `users/${uid}`, { teamId: 't2', updatedAt: w.now() }]]);
      await no(uid, [
        ['up', `users/${uid}`, {
          role: 'auditor', teamId: null, updatedAt: w.now(), lastAuditId: 'a1',
        }],
        ['set', 'audit_logs/a1', w.audit(uid, 'ROLE_CHANGED', uid)],
      ]);
    }
    await no('bekleyen', [['up', 'users/bekleyen',
      { status: 'ACTIVE', updatedAt: w.now() }]]);
    await ok('ali', [['up', 'users/ali',
      { displayName: 'Ali Veli', themeMode: 'dark', updatedAt: w.now() }]]);
  });

  test('admin onaylar; kayıt, denetimle birlikte yazılır (FR-08, IK-25)', async () => {
    const approve = (by) => [
      ['up', 'users/bekleyen', {
        role: 'analyst', teamId: 't1', status: 'ACTIVE', updatedAt: w.now(),
        lastAuditId: 'a1',
      }],
      ['set', 'audit_logs/a1', w.audit(by, 'STATUS_CHANGED', 'bekleyen')],
    ];
    await no('kemal', approve('kemal'));
    await no('admin', w.without(approve('admin'), 'audit_logs/a1'));
    await no('admin', w.patch(approve('admin'), 'users/bekleyen', { teamId: null }));
    await ok('admin', approve('admin'));
  });

  test('IK-27 kullanıcı silinemez', async () => {
    await no('admin', [['del', 'users/ali']]);
    await no('ali', [['del', 'users/ali']]);
  });

  test('IK-28 / TH-02 analist başka ekibin verisini okuyamaz', async () => {
    await assertFails(read('uzak', 'incidents/i1'));
    await assertFails(read('uzakkidemli', 'incidents/i1'));
    await assertFails(read('uzak', 'users/ali'));
    await assertFails(getDocs(collection(as('ali'), 'incidents')));
    await assertSucceeds(getDocs(
      query(collection(as('ali'), 'incidents'), where('teamId', '==', 't1'))));
    await assertSucceeds(read('ali', 'users/admin'));
    for (const uid of ['ali', 'kemal', 'admin', 'denetci']) {
      await assertSucceeds(read(uid, 'incidents/i1'));
    }
  });

  test('TH-09 onaysız ve pasif hesap hiçbir veriye erişemez (SD-18, SD-21)', async () => {
    for (const uid of ['bekleyen', 'pasif']) {
      await assertSucceeds(read(uid, `users/${uid}`));
      for (const path of ['incidents/i1', 'teams/t1', 'users/ali', 'playbooks/p1']) {
        await assertFails(read(uid, path));
      }
    }
    await assertFails(getDoc(
      doc(env.unauthenticatedContext().firestore(), 'incidents/i1')));
    await w.seed(env, { 'shifts/gece': w.shift({ status: 'ACTIVE', ownerId: 'pasif' }) });
    await no('pasif', [['up', 'incidents/i1', { lastActivityAt: w.now() }]]);
  });

  test('TH-03 denetçi hiçbir şey yazamaz', async () => {
    await no('denetci', [['up', 'incidents/i1', { lastActivityAt: w.now() }]]);
    await no('denetci', [['up', 'teams/t1', { name: 'X takımı' }]]);
    await no('denetci', [['set', 'audit_logs/z', w.audit('denetci', 'ROLE_CHANGED', 'x')]]);
    await no('denetci', [['up', 'playbooks/p1', { archived: true }]]);
    await no('denetci', w.close('denetci'));
    await w.seed(env, w.rejectedWorld());
    await no('denetci', w.decide('denetci', 'ASSIGN_TO_INCOMING'));
  });
});

describe('Ekip ve vardiya', () => {
  const plan = (over = {}) => [['set', 'shifts/yeni', w.shift(over)]];

  test('AC-5.2 vardiyayı yalnızca admin, 1-24 saat planlar (FR-18)', async () => {
    const at = (h) => ({ endsAt: new Date(w.T0.toMillis() + h * 3600e3) });
    await ok('admin', plan());
    await no('kemal', plan());
    await no('admin', plan(at(0.5)));
    await no('admin', plan(at(25)));
    await no('admin', plan({ ownerId: 'uzak' }));
    await no('admin', plan({ status: 'ACTIVE' }));
    await no('admin', plan({ openIncidentIds: ['i1'] }));
  });

  test('AC-8.7 bir aylık plan tek işlemde yazılır ve silinir (FR-83, FR-84)', async () => {
    const day = (i) => ({
      startsAt: new Date(w.T0.toMillis() + i * 864e5),
      endsAt: new Date(w.T0.toMillis() + i * 864e5 + 288e5),
    });
    const ids = Array.from({ length: 31 }, (_, i) => `shifts/gun${i}`);
    await no('kemal', ids.map((p, i) => ['set', p, w.shift(day(i))]));
    await ok('admin', ids.map((p, i) => ['set', p, w.shift(day(i))]));
    await no('ali', ids.map((p) => ['del', p]));
    await ok('admin', ids.map((p) => ['del', p]));
  });

  test('başlamış vardiya düzenlenemez, silinemez (FR-19)', async () => {
    await ok('admin', [['up', 'shifts/sabah', { ownerId: 'can' }]]);
    await no('admin', [['up', 'shifts/gece', { ownerId: 'can' }]]);
    await no('admin', [['del', 'shifts/gece']]);
    await ok('admin', [['del', 'shifts/sabah']]);
    await w.seed(env, w.submittedWorld());
    await no('admin', [['del', 'shifts/sabah']]);
    await no('admin', [['up', 'shifts/sabah', { ownerId: 'can' }]]);
  });

  test('IK-01 yürürlükte vardiya varken ikincisi başlatılamaz (SD-10)', async () => {
    const start = [
      ['up', 'shifts/sabah', { status: 'ACTIVE', activatedAt: w.now() }],
      ['up', 'teams/t1', { currentShiftId: 'sabah' }],
    ];
    await no('zeynep', start);
    await w.seed(env, {
      'teams/t1': { name: 'SOC', archived: false, currentShiftId: null, createdAt: w.T0 },
      'shifts/gece': w.shift({ status: 'CLOSED' }),
    });
    await no('ali', start);
    await no('zeynep', [start[0]]);
    await no('zeynep', [start[1]]);
    await ok('zeynep', start);
  });

  test('ekibi admin yönetir; vardiyası süren ekip arşivlenemez (FR-17)', async () => {
    const team = { name: 'Bulut', archived: false, currentShiftId: null, createdAt: w.now() };
    await ok('admin', [['set', 'teams/t3', team]]);
    await no('kemal', [['set', 'teams/t4', team]]);
    await no('admin', [['up', 'teams/t1', { archived: true }]]);
    await ok('admin', [['up', 'teams/t2', { archived: true }]]);
  });
});

describe('Devir başlatma ve gönderme', () => {
  test('AC-5.3 nöbetçi bütün açık olaylarla başlatır (FR-28)', async () => {
    await ok('ali', w.startHandover());
  });

  test('IK-04 eksik olayla devir başlatılamaz', async () => {
    await no('ali', w.startHandover(['i1']));
    await no('ali', w.startHandover([]));
    await no('ali', w.startHandover(['i2', 'i1']));
    await no('ali', w.patch(w.startHandover(), 'handovers/h1', { itemCount: 1 }));
  });

  test('IK-06 kendine devir yapılamaz, başkasının vardiyası devredilemez', async () => {
    await no('zeynep', w.startHandover());
    await w.seed(env, { 'shifts/sabah': w.shift({ ownerId: 'ali' }) });
    await no('ali', w.startHandover(['i1', 'i2'], { toUserId: 'ali' }));
  });

  test('IK-05 zorunlu alanı eksik kalem gönderilemez', async () => {
    const draft = (over) => w.submittedWorld({
      'handover_items/h1_i1': w.item('i1', over),
    });
    const send = [['up', 'handover_items/h1_i1',
      { status: 'PENDING', updatedAt: w.now() }]];
    await w.seed(env, draft({ summary: 'kısa' }));
    await no('ali', send);
    await w.seed(env, draft({ severity: 'HIGH', riskAndCondition: '' }));
    await no('ali', send);
    await w.seed(env, draft({ riskAndCondition: '' }));
    await no('zeynep', send);
    await ok('ali', send);
  });

  test('taslak iptal edilir, gönderilmiş devir iptal edilemez (FR-32)', async () => {
    const cancel = [
      ['up', 'handovers/h1', { status: 'CANCELLED', pendingItemIds: [] }],
      ['up', 'shifts/gece', { status: 'ACTIVE' }],
      ['up', 'shifts/sabah', { incomingHandoverId: null }],
      ['up', 'incidents/i1', { activeItemId: null }],
      ['up', 'incidents/i2', { activeItemId: null }],
    ];
    await w.seed(env, w.submittedWorld());
    await no('ali', cancel);
    await w.seed(env, w.submittedWorld({ 'handovers/h1': w.handover(['i1', 'i2']) }));
    await no('zeynep', cancel);
    await ok('ali', cancel);
  });
});

describe('Kabul, ret ve karar', () => {
  beforeEach(async () => { await w.seed(env, w.submittedWorld()); });

  test('AC-5.4 kabul sorumluluğu, vardiyayı ve zinciri birlikte geçirir (IK-13)',
    async () => {
      const ops = w.accept();
      for (const missing of ['handovers/h1', 'incidents/i1', 'shifts/sabah',
        'shifts/gece', 'custody_events/a1', 'handover_items/h1_i1']) {
        await no('zeynep', w.without(ops, missing));
      }
      await ok('zeynep', ops);
    });

  test('IK-07 kabulü yalnızca gelen nöbetçi, tek tek yapar', async () => {
    await no('ali', w.accept('i1', { by: 'ali' }));
    await no('can', w.accept('i1', { by: 'can' }));
    await no('zeynep', w.patch(w.accept(), 'handovers/h1', { pendingItemIds: [] }));
  });

  test('IK-08 kritik kalem geri okumasız kabul edilemez', async () => {
    await no('zeynep', w.accept('i2', { text: null }));
    await no('zeynep', w.accept('i2', { text: 'tamam' }));
    await ok('zeynep', w.accept('i2'));
  });

  test('IK-08 kalemdeki önem düşük yazılarak geri okumadan kaçılamaz', async () => {
    await w.seed(env, w.submittedWorld({
      'handover_items/h1_i2': w.item('i2', { status: 'PENDING', severity: 'LOW' }),
    }));
    await no('zeynep', w.accept('i2', { text: null }));
  });

  test('TH-04 / IK-25 denetim kaydı olmadan kabul yapılamaz', async () => {
    await no('zeynep', w.without(w.accept(), 'audit_logs/a1'));
    await no('zeynep', w.patch(w.accept(), 'audit_logs/a1', { action: 'ITEM_REJECTED' }));
    await no('zeynep', w.patch(w.accept(), 'audit_logs/a1', { targetId: 'h1_i2' }));
  });

  test('TH-05 işlem başkasının adına yazılamaz', async () => {
    await no('zeynep', w.patch(w.accept(), 'audit_logs/a1', { actorId: 'can' }));
  });

  test('TH-06 sahte zaman yazılamaz', async () => {
    await no('zeynep', w.patch(w.accept(), 'audit_logs/a1', { at: w.T0 }));
    await no('ali', [['up', 'incidents/i1', { lastActivityAt: w.T0 }]]);
  });

  test('TH-08 bekleyen kalem listesi elle boşaltılamaz', async () => {
    await no('zeynep', [['up', 'handovers/h1', { pendingItemIds: ['h1_i2'] }]]);
    await no('ali', [['up', 'handovers/h1', { pendingItemIds: [] }]]);
    await no('ali', [['up', 'shifts/gece', { openIncidentIds: ['i2'] }]]);
  });

  test('IK-09 ret gerekçe, eskalasyon ve denetim ister', async () => {
    await no('zeynep', w.reject('zeynep', 'olmaz'));
    await no('zeynep', w.without(w.reject(), 'escalations/h1_i1_0'));
    await no('zeynep', w.without(w.reject(), 'audit_logs/a1'));
    await no('can', w.reject('can'));
    await ok('zeynep', w.reject());
  });

  test('IK-10 üç karar da çalışır; admin üstlenemez', async () => {
    for (const [by, decision] of [['kemal', 'ASSIGN_TO_INCOMING'],
      ['kemal', 'TAKE_OVER'], ['kemal', 'SEND_BACK'], ['admin', 'ASSIGN_TO_INCOMING'],
      ['admin', 'SEND_BACK']]) {
      await w.seed(env, w.rejectedWorld());
      await ok(by, w.decide(by, decision));
    }
    await w.seed(env, w.rejectedWorld());
    await no('admin', w.decide('admin', 'TAKE_OVER'));
    await no('can', w.decide('can', 'ASSIGN_TO_INCOMING'));
    await no('uzakkidemli', w.decide('uzakkidemli', 'TAKE_OVER'));
    await no('kemal', w.patch(w.decide('kemal', 'TAKE_OVER'), 'handover_items/h1_i1',
      { decisionReason: 'öyle' }));
  });

  test('IK-11 kalem ikinci kez düzeltmeye gönderilemez', async () => {
    await w.seed(env, w.rejectedWorld({
      'handover_items/h1_i1': w.item('i1', {
        status: 'REJECTED', rejectedBy: 'zeynep', rejectReason: w.reason,
        correctionCount: 1,
      }),
      'escalations/h1_i1_1': w.escalation({
        kind: 'HANDOVER_REJECTION', handoverItemId: 'h1_i1',
      }),
    }));
    const ops = w.decide('kemal', 'SEND_BACK').map((o) =>
      (o[1] === 'escalations/h1_i1_0' ? [o[0], 'escalations/h1_i1_1', o[2]] : o));
    await no('kemal', ops);
    await no('kemal', w.patch(ops, 'handover_items/h1_i1', { correctionCount: 2 }));
  });

  test('IK-12 taraf olan ya da reddeden karar veremez', async () => {
    const seniorParty = { ...w.people.zeynep, role: 'senior_analyst' };
    await w.seed(env, w.rejectedWorld({ 'users/zeynep': seniorParty }));
    await no('zeynep', w.decide('zeynep', 'TAKE_OVER'));
    await w.seed(env, w.rejectedWorld({
      'users/zeynep': seniorParty,
      'handovers/h1': w.handover(['i1', 'i2'], { status: 'SUBMITTED', toUserId: 'can' }),
      'shifts/sabah': w.shift({ ownerId: 'can', incomingHandoverId: 'h1' }),
    }));
    await no('zeynep', w.decide('zeynep', 'TAKE_OVER'));
    await ok('kemal', w.decide('kemal', 'TAKE_OVER'));
  });

  test('TH-12 kabul edenin adı, zamanı ve geri okuması sonradan değişmez (IK-16)',
    async () => {
      await ok('zeynep', w.accept('i2'));
      for (const uid of ['zeynep', 'ali', 'kemal', 'admin']) {
        await no(uid, [['up', 'handover_items/h1_i2',
          { readBack: 'başka bir metin yazıyorum', updatedAt: w.now() }]]);
        await no(uid, [['up', 'handover_items/h1_i2',
          { status: 'PENDING', updatedAt: w.now() }]]);
      }
    });

  test('SD-04 gelen nöbetçiyi yalnızca admin, denetim kaydıyla değiştirir', async () => {
    const change = (by, to = 'can') => [
      ['up', 'handovers/h1', { toUserId: to, lastAuditId: 'a1' }],
      ['up', 'shifts/sabah', { ownerId: to }],
      ['set', 'audit_logs/a1', w.audit(by, 'INCOMING_CHANGED', 'h1')],
    ];
    await no('kemal', change('kemal'));
    await no('admin', change('admin', 'ali'));
    await no('admin', change('admin', 'uzak'));
    await no('admin', w.without(change('admin'), 'audit_logs/a1'));
    await no('admin', w.without(change('admin'), 'shifts/sabah'));
    await ok('admin', change('admin'));
  });

  test('SD-27 önem değişince kalem de değişir', async () => {
    const raise = [
      ['up', 'incidents/i1', { severity: 'HIGH', severityRank: 3, lastActivityAt: w.now() }],
      ['up', 'handover_items/h1_i1', { severity: 'HIGH', updatedAt: w.now() }],
    ];
    await no('ali', [raise[0]]);
    await no('ali', [raise[1]]);
    await ok('ali', raise);
  });
});

describe('Devri tamamlama', () => {
  test('TH-07 / IK-14 bekleyen kalem varken vardiya kapanamaz', async () => {
    await w.seed(env, w.submittedWorld());
    await no('zeynep', w.complete());
    await no('ali', [['up', 'shifts/gece', { status: 'CLOSED', closedAt: w.now() }]]);
  });

  test('IK-15 devir, iki vardiya ve ekip ya birlikte değişir ya hiç', async () => {
    await w.seed(env, w.completedWorld());
    for (const missing of ['shifts/gece', 'shifts/sabah', 'teams/t1', 'audit_logs/a1',
      'handovers/h1']) {
      await no('zeynep', w.without(w.complete(), missing));
    }
    await no('ali', w.complete());
    await ok('zeynep', w.complete());
  });

  test('SD-01 kalemsiz devir açık onay ister', async () => {
    await w.seed(env, {
      ...w.completedWorld(),
      'handovers/h1': w.handover([], { status: 'SUBMITTED', submittedAt: w.T0 }),
    });
    await no('zeynep', w.complete());
    await ok('zeynep', w.complete({ emptyConfirmed: true }));
  });

  test('IK-16 tamamlanan devir değişmez', async () => {
    await w.seed(env, {
      ...w.completedWorld(),
      'handovers/h1': w.handover([], { status: 'COMPLETED', itemCount: 2 }),
    });
    await no('ali', [['up', 'handovers/h1', { generalNote: 'sonradan' }]]);
    await no('admin', [['del', 'handovers/h1']]);
  });
});

describe('Olay', () => {
  const create = (by, shiftId, ids, over = {}) => [
    ['set', 'incidents/yeni', w.incident({
      status: 'OPEN', ownerId: by, openedBy: by, ownerShiftId: shiftId,
      openedAt: w.now(), lastActivityAt: w.now(), noteUpdatedAt: null, ...over,
    })],
    ['up', `shifts/${shiftId}`, { openIncidentIds: ids }],
  ];

  test('IK-03 olayı yalnızca nöbetçi, vardiya listesine ekleyerek açar', async () => {
    const ops = create('ali', 'gece', ['i1', 'i2', 'yeni']);
    await no('ali', [ops[0]]);
    await no('zeynep', create('zeynep', 'sabah', ['yeni']));
    await no('kemal', create('kemal', 'gece', ['i1', 'i2', 'yeni']));
    await no('ali', create('ali', 'gece', ['i1', 'i2', 'yeni'], { ownerId: 'zeynep' }));
    await ok('ali', ops);
  });

  test('SD-25 elli açık olaydan sonra yenisi açılamaz', async () => {
    const fifty = Array.from({ length: 50 }, (_, i) => `x${i}`);
    await w.seed(env, {
      'shifts/gece': w.shift({ status: 'ACTIVE', openIncidentIds: fifty }),
    });
    await no('ali', create('ali', 'gece', [...fifty, 'yeni']));
  });

  test('SD-02 devir sürerken açılan olay kalem olmadan açılamaz', async () => {
    await w.seed(env, w.submittedWorld());
    const ids = ['i1', 'i2', 'yeni'];
    await no('ali', create('ali', 'gece', ids));
    await ok('ali', [
      ...create('ali', 'gece', ids, { activeItemId: 'h1_yeni' }),
      ['set', 'handover_items/h1_yeni', w.item('yeni', {
        summary: '', nextStep: '', riskAndCondition: '',
        createdAt: w.now(), updatedAt: w.now(),
      })],
      ['up', 'handovers/h1', {
        pendingItemIds: ['h1_i1', 'h1_i2', 'h1_yeni'], itemCount: 3,
      }],
    ]);
  });

  test('FR-45 durum geçişleri tabloya uyar', async () => {
    const move = (status) => [['up', 'incidents/i1', { status, lastActivityAt: w.now() }]];
    await no('ali', move('OPEN'));
    await no('ali', move('CLOSED'));
    await no('kemal', move('CONTAINED'));
    await ok('ali', move('CONTAINED'));
    await no('ali', move('INVESTIGATING'));
    await ok('ali', move('RESOLVED'));
    await ok('ali', move('INVESTIGATING'));
  });

  test('IK-19 sorumlu yükseltir, kıdemli denetim kaydıyla düşürür', async () => {
    const move = (severity, severityRank, more = {}) => ['up', 'incidents/i1',
      { severity, severityRank, lastActivityAt: w.now(), ...more }];
    await no('ali', [move('LOW', 1)]);
    await no('ali', [move('CRITICAL', 1)]);
    await no('kemal', [move('LOW', 1)]);
    await ok('ali', [move('HIGH', 3)]);
    await ok('kemal', [move('LOW', 1, { lastAuditId: 'a1' }),
      ['set', 'audit_logs/a1', w.audit('kemal', 'SEVERITY_LOWERED', 'i1')]]);
  });

  test('IK-17 kapatma yetki, zorunlu alan ve denetim ister', async () => {
    const resolved = () => w.seed(env, { 'incidents/i1': w.incident({ status: 'RESOLVED' }) });
    await no('kemal', w.close('kemal')); // henüz çözülmedi
    await resolved();
    await no('ali', w.close('ali'));
    await no('kemal', w.close('kemal', 'i1', { rootCause: '' }));
    await no('kemal', w.close('kemal', 'i1', { outcome: 'BILMIYORUM' }));
    await no('kemal', w.without(w.close('kemal'), 'audit_logs/a1'));
    await no('kemal', w.without(w.close('kemal'), 'shifts/gece'));
    await ok('kemal', w.close('kemal'));
    await resolved();
    await ok('admin', w.close('admin'));
  });

  test('IK-18 kritik olayı kendi sorumlusu kapatamaz', async () => {
    await w.seed(env, {
      'incidents/i2': w.incident({
        severity: 'CRITICAL', status: 'RESOLVED', ownerId: 'kemal', ownerShiftId: null,
      }),
      'shifts/gece': w.shift({ status: 'ACTIVE', openIncidentIds: ['i1'] }),
    });
    const ops = (by) => w.without(w.close(by, 'i2'), 'shifts/gece');
    await no('kemal', ops('kemal'));
    await ok('selin', ops('selin'));
  });

  test('SD-24 tekrar, kendisini ya da başka bir tekrarı gösteremez', async () => {
    await w.seed(env, {
      'incidents/i1': w.incident({ status: 'RESOLVED' }),
      'incidents/kopya': w.incident({ status: 'CLOSED', outcome: 'DUPLICATE' }),
    });
    const dup = (id) => w.close('kemal', 'i1', { outcome: 'DUPLICATE', duplicateOfId: id });
    await no('kemal', dup('i1'));
    await no('kemal', dup('kopya'));
    await no('kemal', dup(null));
    await ok('kemal', dup('i2'));
  });

  test('SD-03 devirdeki olay kapanınca kalem ve devir birlikte sonuçlanır', async () => {
    const world = w.rejectedWorld({
      'incidents/i1': w.incident({ status: 'RESOLVED', activeItemId: 'h1_i1' }),
    });
    await w.seed(env, world);
    await no('kemal', w.close('kemal'));
    await ok('kemal', [
      ...w.close('kemal'),
      ['up', 'handover_items/h1_i1',
        { status: 'SETTLED', settledBy: 'INCIDENT_CLOSED', updatedAt: w.now() }],
      ['up', 'handovers/h1', { pendingItemIds: ['h1_i2'] }],
      ['up', 'escalations/h1_i1_0', {
        status: 'DECIDED', decision: 'Olay kapandı', decidedBy: 'kemal', closedAt: w.now(),
      }],
    ]);
  });

  test('IK-20 atama kendine ya da nöbetçiye, devir dışında yapılır', async () => {
    await no('ali', w.assign('ali', 'zeynep', null));
    await no('kemal', w.assign('kemal', 'selin', null));
    await no('kemal', w.without(w.assign('kemal', 'kemal', null), 'custody_events/a1'));
    await no('kemal', w.without(w.assign('kemal', 'kemal', null), 'shifts/gece'));
    await ok('kemal', w.assign('kemal', 'kemal', null));
    await w.seed(env, w.submittedWorld());
    await no('kemal', w.assign('kemal', 'kemal', null));
  });

  test('IK-20 nöbetçiye atanan olay onun vardiya listesine girer', async () => {
    await w.seed(env, {
      'incidents/i3': w.incident({ ownerId: 'kemal', ownerShiftId: null }),
    });
    const ops = [
      ['up', 'incidents/i3', {
        ownerId: 'ali', ownerShiftId: 'gece', lastActivityAt: w.now(), lastAuditId: 'a1',
      }],
      ['up', 'shifts/gece', { openIncidentIds: ['i1', 'i2', 'i3'] }],
      ['set', 'custody_events/a1', {
        incidentId: 'i3', teamId: 't1', type: 'TRANSFERRED', evidenceId: null,
        fromUserId: 'kemal', toUserId: 'ali', reason: 'Atama', actorId: 'kemal',
        at: w.now(),
      }],
      ['set', 'audit_logs/a1', w.audit('kemal', 'INCIDENT_ASSIGNED', 'i3')],
    ];
    await no('kemal', w.without(ops, 'shifts/gece'));
    await no('kemal', w.patch(w.without(ops, 'shifts/gece'), 'incidents/i3',
      { ownerShiftId: null }));
    await ok('kemal', ops);
  });

  test('SD-05 önceki gelen nöbetçide kalan olay, yeni nöbetçiye atanır', async () => {
    await w.seed(env, {
      'shifts/gece': w.shift({ status: 'ACTIVE', ownerId: 'can' }),
      'incidents/i1': w.incident({ ownerId: 'zeynep' }),
    });
    await ok('kemal', w.patch(w.assign('kemal', 'can', 'gece').map((o) =>
      (o[1] === 'shifts/gece' ? [o[0], o[1], { openIncidentIds: ['i1'] }] : o)),
    'custody_events/a1', { fromUserId: 'zeynep' }));
  });

  test('vardiya dışında üstlenilen olay, nöbette listeye bağlanır (IK-04)', async () => {
    await w.seed(env, { 'incidents/i3': w.incident({ ownerShiftId: null }) });
    await ok('ali', [
      ['up', 'incidents/i3', { ownerShiftId: 'gece' }],
      ['up', 'shifts/gece', { openIncidentIds: ['i1', 'i2', 'i3'] }],
    ]);
  });

  test('SD-23 kapalı olayı kıdemli analist açar ve sorumlusu olur', async () => {
    await w.seed(env, {
      'incidents/i3': w.incident({ status: 'CLOSED', ownerShiftId: null, closedAt: w.T0 }),
    });
    const reopen = (by) => [
      ['up', 'incidents/i3', {
        status: 'INVESTIGATING', ownerId: by, ownerShiftId: null, outcome: null,
        rootCause: null, lessons: null, duplicateOfId: null, closedAt: null,
        closedBy: null, lastActivityAt: w.now(), lastAuditId: 'a1',
      }],
      ['set', 'custody_events/a1', {
        incidentId: 'i3', teamId: 't1', type: 'TRANSFERRED', evidenceId: null,
        fromUserId: 'ali', toUserId: by, reason: 'Yeniden açıldı', actorId: by,
        at: w.now(),
      }],
      ['set', 'audit_logs/a1', w.audit(by, 'INCIDENT_REOPENED', 'i3')],
    ];
    await no('can', reopen('can'));
    await no('admin', reopen('admin'));
    await ok('kemal', reopen('kemal'));
  });

  test('TH-10 sınırı aşan metin reddedilir', async () => {
    const edit = (title) => [['up', 'incidents/i1', {
      title, description: 'Yeterince uzun açıklama.', titleSearch: ['a'],
      lastActivityAt: w.now(),
    }]];
    await no('ali', edit('a'.repeat(121)));
    await no('ali', edit('     '));
    await no('ali', [['up', 'incidents/i1', {
      note: { summary: 'a'.repeat(501), nextStep: '', riskAndCondition: '' },
      noteUpdatedAt: w.now(),
    }]]);
    await ok('ali', edit('Düzeltilmiş başlık'));
  });
});

describe('Çizelge, zincir ve denetim kaydı', () => {
  const comment = (by, over = {}) => [
    ['set', 'incident_events/y1', {
      incidentId: 'i1', teamId: 't1', type: 'COMMENT', text: 'IP engellendi.',
      fromValue: null, toValue: null, actorId: by, at: w.now(), ...over,
    }],
    ['up', 'incidents/i1', { lastActivityAt: w.now() }],
  ];

  test('AC-5.5 yorumu ekip yazar, başkası adına yazamaz (FR-50)', async () => {
    await no('uzak', comment('uzak'));
    await no('admin', comment('admin'));
    await no('can', comment('ali'));
    await no('can', [comment('can', { type: 'CLOSED' })[0]]);
    await ok('can', comment('can'));
  });

  test('IK-24 kayıtlar güncellenemez ve silinemez, admin dahil', async () => {
    const at = w.T0;
    await w.seed(env, {
      'incident_events/e': { teamId: 't1', actorId: 'ali', at, text: 'x' },
      'custody_events/c': { teamId: 't1', actorId: 'ali', at, reason: 'x' },
      'audit_logs/a': { teamId: 't1', actorId: 'ali', at, reason: 'x' },
    });
    for (const uid of ['ali', 'kemal', 'admin', 'denetci']) {
      for (const path of ['incident_events/e', 'custody_events/c', 'audit_logs/a']) {
        await assertFails(updateDoc(doc(as(uid), path), { actorId: 'can' }));
        await assertFails(deleteDoc(doc(as(uid), path)));
      }
    }
  });

  test('denetim kaydını yalnızca admin ve denetçi okur (FR-80)', async () => {
    await w.seed(env, { 'audit_logs/a': w.audit('ali', 'ITEM_ACCEPTED', 'x', { at: w.T0 }) });
    await assertSucceeds(read('admin', 'audit_logs/a'));
    await assertSucceeds(read('denetci', 'audit_logs/a'));
    await assertFails(read('kemal', 'audit_logs/a'));
    await assertFails(read('ali', 'audit_logs/a'));
  });

  test('kanıtı sorumlu, zincir halkasıyla ekler (FR-54, FR-55)', async () => {
    await no('can', w.addEvidence({ collectedBy: 'can' }));
    await no('ali', w.addEvidence({ sha256: 'xyz' }));
    await no('ali', w.addEvidence({ collectedAt: new Date(Date.now() + 864e5) }));
    await no('ali', w.without(w.addEvidence(), 'incidents/i1'));
    await ok('ali', w.addEvidence());
  });

  test('IK-22 kanıt değiştirilemez, silinemez; bir kez geçersiz sayılır', async () => {
    await w.seed(env, { 'evidence/k1': w.evidence({ createdAt: w.T0 }) });
    await no('ali', [['up', 'evidence/k1', { sha256: 'cd'.repeat(32) }]]);
    await no('ali', [['del', 'evidence/k1']]);
    await no('admin', [['del', 'evidence/k1']]);
    await no('can', w.voidEvidence('can'));
    await no('ali', w.without(w.voidEvidence(), 'audit_logs/a1'));
    await ok('ali', w.voidEvidence());
    await no('ali', [['up', 'evidence/k1', { voided: false }]]);
  });

  test('IK-21 zincire sahte devir halkası yazılamaz', async () => {
    await no('can', [['set', 'custody_events/s1', {
      incidentId: 'i1', teamId: 't1', type: 'TRANSFERRED', evidenceId: null,
      fromUserId: 'ali', toUserId: 'can', reason: 'uydurma', actorId: 'can', at: w.now(),
    }]]);
    await w.seed(env, w.submittedWorld());
    await no('zeynep', w.patch(w.accept(), 'custody_events/a1', { fromUserId: 'can' }));
  });
});

describe('Varlık, IOC, eskalasyon, playbook, bildirim', () => {
  test('AC-5.6 varlık ve IOC yalnızca açık olayın sorumlusuna açıktır (FR-68)',
    async () => {
      const asset = (by) => [
        ['set', 'assets/v1', {
          incidentId: 'i1', teamId: 't1', name: 'srv-web-01', type: 'SERVER',
          criticality: 'HIGH', addedBy: by, createdAt: w.now(),
        }],
        ['up', 'incidents/i1', { assetCount: 1, lastActivityAt: w.now() }],
      ];
      await no('can', asset('can'));
      await no('ali', [asset('ali')[0]]);
      await ok('ali', asset('ali'));
      await ok('ali', [['up', 'assets/v1', { name: 'srv-web-02' }]]);
      await no('ali', [['del', 'assets/v1']]);
      await ok('ali', [['del', 'assets/v1'],
        ['up', 'incidents/i1', { assetCount: 0, lastActivityAt: w.now() }]]);
      const ioc = [
        ['set', 'indicators/g1', {
          incidentId: 'i1', teamId: 't1', type: 'IPV4', value: '10.0.0.1',
          addedBy: 'ali', createdAt: w.now(),
        }],
        ['up', 'incidents/i1', { indicatorCount: 1, lastActivityAt: w.now() }],
      ];
      await ok('ali', ioc);
      await w.seed(env, { 'incidents/i1': w.incident({ status: 'CLOSED' }) });
      await no('ali', ioc);
    });

  test('eskalasyonu sorumlu açar, kıdemli karar verir (FR-60 - FR-63)', async () => {
    const open = (by) => [['set', 'escalations/e1',
      w.escalation({ openedBy: by, openedAt: w.now() })]];
    await no('can', open('can'));
    await ok('ali', open('ali'));
    const end = (by, status, decision) => [['up', 'escalations/e1', {
      status, decision, decidedBy: status === 'DECIDED' ? by : null, closedAt: w.now(),
    }]];
    await no('ali', end('ali', 'DECIDED', w.reason));
    await no('can', end('can', 'WITHDRAWN', null));
    await no('kemal', end('kemal', 'DECIDED', 'tamam'));
    await ok('kemal', end('kemal', 'DECIDED', w.reason));
    await no('ali', end('ali', 'WITHDRAWN', null));
  });

  test('ret eskalasyonu kalemden ayrı kapatılamaz (IK-10)', async () => {
    await w.seed(env, w.rejectedWorld());
    await no('kemal', [['up', 'escalations/h1_i1_0', {
      status: 'DECIDED', decision: w.reason, decidedBy: 'kemal', closedAt: w.now(),
    }]]);
    await no('zeynep', [['up', 'escalations/h1_i1_0', {
      status: 'WITHDRAWN', decision: null, decidedBy: null, closedAt: w.now(),
    }]]);
  });

  test('IK-23 çalıştırma şablonla başlar, bitince değişmez', async () => {
    const step = (text, state = 'TODO') => ({ text, state, note: '', by: null, at: null });
    const start = (by, steps) => [
      ['set', 'playbook_runs/r1', {
        incidentId: 'i1', teamId: 't1', playbookId: 'p1', playbookName: 'Oltalama',
        steps, status: 'RUNNING', abortReason: null, startedBy: by, startedAt: w.now(),
        finishedAt: null,
      }],
      ['up', 'playbooks/p1', { runCount: 1, lastRunId: 'r1' }],
    ];
    const two = [step('Adresi engelle'), step('Kişiyi ara')];
    await no('can', start('can', two));
    await no('ali', start('ali', [two[0]]));
    await ok('ali', start('ali', two));
    await no('admin', [['del', 'playbooks/p1']]);
    await no('ali', [['up', 'playbook_runs/r1', { status: 'ABORTED', abortReason: 'x',
      finishedAt: w.now() }]]);
    await ok('ali', [['up', 'playbook_runs/r1', {
      steps: [step('Adresi engelle', 'DONE'), step('Kişiyi ara', 'DONE')],
      status: 'COMPLETED', finishedAt: w.now(),
    }]]);
    await no('ali', [['up', 'playbook_runs/r1', { steps: two }]]);
  });

  test('şablonu kıdemli ve admin yönetir (FR-69 - FR-71)', async () => {
    const edit = (by) => [['up', 'playbooks/p1',
      { archived: true, updatedBy: by, updatedAt: w.now() }]];
    await no('ali', edit('ali'));
    await ok('kemal', edit('kemal'));
    await no('kemal', [['del', 'playbooks/p1']]);
    await ok('admin', [['del', 'playbooks/p1']]);
  });

  test('AC-5.7 bildirimi yalnızca alıcısı okur ve siler (FR-77, FR-78)', async () => {
    const note = (actorId) => [['set', 'notifications/n1', {
      userId: 'zeynep', type: 'HANDOVER_SUBMITTED', title: 'Devir geldi',
      route: '/devirler/h1/teslim-al', actorId, read: false, createdAt: w.now(),
    }]];
    await no('ali', note('can'));
    await no('denetci', note('denetci'));
    await ok('ali', note('ali'));
    await assertFails(read('ali', 'notifications/n1'));
    await assertFails(read('admin', 'notifications/n1'));
    await no('zeynep', [['up', 'notifications/n1', { title: 'x' }]]);
    await ok('zeynep', [['up', 'notifications/n1', { read: true }]]);
    await no('ali', [['del', 'notifications/n1']]);
    await ok('zeynep', [['del', 'notifications/n1']]);
  });

  test('rol tanımlarını yalnızca admin, bir kez yazar', async () => {
    const role = { label: 'Analist', description: 'Nöbet tutar.', menu: ['/'] };
    await no('kemal', [['set', 'roles/analyst', role]]);
    await no('admin', [['set', 'roles/patron', role]]);
    await ok('admin', [['set', 'roles/analyst', role]]);
    await no('admin', [['up', 'roles/analyst', { label: 'Başka' }]]);
    await assertSucceeds(read('ali', 'roles/analyst'));
  });

  test('tanımlanmamış koleksiyon kapalıdır', async () => {
    await assertFails(setDoc(doc(as('admin'), 'baska/x'), { a: 1 }));
    await assertFails(read('admin', 'baska/x'));
  });
});

describe('Belge erişim sınırı (docs/06 bölüm 5)', () => {
  test('AC-5.8 elli olaylı devir tek işlemde başlar', async () => {
    const ids = Array.from({ length: 50 }, (_, i) => `olay${i}`);
    const extra = Object.fromEntries(ids.map((i) => [`incidents/${i}`, w.incident()]));
    await w.seed(env, {
      ...extra,
      'shifts/gece': w.shift({ status: 'ACTIVE', openIncidentIds: ids }),
    });
    await ok('ali', w.startHandover(ids));
  });
});
