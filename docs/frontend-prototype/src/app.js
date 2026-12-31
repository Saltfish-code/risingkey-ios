/* =========================================================
   RisingKey · 飞凡 R7 车控概念原型 v6
   纯前端原型：所有车况、回执、登录、蓝牙状态均为本地模拟，
   不含后端、蓝牙、TSP 请求。接口约定见 API-CONTRACT.md。

   需要替换的模拟入口：
   - makeState / applyPreset
   - manualSync / wakeUp
   - triggerUnlock / triggerLock / sendWindows / confirmOpenTrunk / toggleSeek
   - applyClimate / setLevel / runScene
   - submitLogin / doLogout / sendCode
   ========================================================= */
(() => {
  'use strict';

  const $ = (s, r = document) => r.querySelector(s);
  const $$ = (s, r = document) => Array.from(r.querySelectorAll(s));
  const ICON = (name) => `<svg class="ic" aria-hidden="true"><use href="#i-${name}"></use></svg>`;
  const clone = (o) => JSON.parse(JSON.stringify(o));
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const pad = (n) => String(n).padStart(2, '0');

  /* ---------------- 数据 ---------------- */

  const TRIPS = [
    { id: 't1', day: 'today', date: '今天', start: '08:42', end: '09:14', from: '家', to: '公司', km: 18.4, min: 32, energy: 2.7, per100: 14.7, avg: 34.5, max: 78, startSoc: 84, endSoc: 78, rangeDelta: 32, regen: 0.6, speed: [18, 36, 52, 68, 72, 40, 22, 48, 60, 31, 14] },
    { id: 't2', day: 'today', date: '今天', start: '12:18', end: '12:41', from: '公司', to: '客户现场', km: 11.2, min: 23, energy: 1.8, per100: 16.1, avg: 29.2, max: 62, startSoc: 78, endSoc: 75, rangeDelta: 17, regen: 0.4, speed: [12, 28, 44, 58, 32, 20, 38, 46, 26, 15] },
    { id: 't3', day: 'yesterday', date: '昨天', start: '19:05', end: '19:52', from: '公司', to: '家', km: 26.8, min: 47, energy: 4.1, per100: 15.3, avg: 34.2, max: 91, startSoc: 92, endSoc: 84, rangeDelta: 44, regen: 0.9, speed: [24, 58, 86, 91, 74, 48, 30, 52, 66, 38, 16] },
    { id: 't4', day: 'earlier', date: '前天', start: '10:15', end: '10:58', from: '家', to: '机场', km: 25.3, min: 43, energy: 4.2, per100: 16.6, avg: 35.3, max: 96, startSoc: 90, endSoc: 82, rangeDelta: 42, regen: 0.8, speed: [20, 46, 78, 96, 82, 56, 34, 48, 62, 40, 18] }
  ];

  const WEEK = { km: 186.4, trips: 11, per100: 15.9, energy: 29.6, bars: [18.2, 32.4, 12.8, 41.6, 21.3, 30.5, 29.6] };

  const SCENES = {
    winter: {
      label: '冬日出行', short: '冬日', total: 4,
      steps: [
        { patch: { power: true, target: 26, mode: 'heat', driverVent: 0, passengerVent: 0, driverHeat: 0, passengerHeat: 0, rearDefrost: false } },
        { patch: { driverHeat: 2 } },
        { patch: { passengerHeat: 2 } },
        { patch: { rearDefrost: true } }
      ],
      offPatch: { power: false, mode: null, driverHeat: 0, passengerHeat: 0, rearDefrost: false }
    },
    summer: {
      label: '夏日出行', short: '夏日', total: 3,
      steps: [
        { patch: { power: true, target: 22, mode: 'cool', driverVent: 0, passengerVent: 0, driverHeat: 0, passengerHeat: 0, rearDefrost: false } },
        { patch: { driverVent: 2 } },
        { patch: { passengerVent: 2 } }
      ],
      offPatch: { power: false, mode: null, driverVent: 0, passengerVent: 0 }
    }
  };

  const PRESET_NAMES = {
    locked: '已锁默认', active: '解锁 · 制冷', winter: '冬日备车',
    warn: '低电 · 胎压', offline: '车辆离线', charging: '充电中', custom: '自定义'
  };

  const WIN_NAMES = { fl: '左前', fr: '右前', rl: '左后', rr: '右后' };
  const SENS_NAMES = { conservative: '保守', normal: '标准', sensitive: '灵敏' };
  const APPEARANCE_NAMES = { auto: '跟随时间', light: '日间', dark: '夜间' };
  const DAY_NAMES = { 1: '周一', 2: '周二', 3: '周三', 4: '周四', 5: '周五', 6: '周六', 7: '周日' };
  const TRAVEL_DEFS = {
    summer: {
      name: '夏日出行', short: '夏日', icon: 'sun',
      desc: '炎热夏季，预约开启夏日出行，自动开启空调与座椅通风，上车就是清爽座舱。',
      items: [
        { key: 'ac', name: '空调调温', value: '22°C' },
        { key: 'driverVent', name: '主驾座椅通风', value: '中强度' },
        { key: 'passengerVent', name: '副驾座椅通风', value: '中强度' }
      ]
    },
    winter: {
      name: '冬日出行', short: '冬日', icon: 'snow',
      desc: '寒冷冬季，预约开启冬日出行，自动开启空调、座椅加热等，上车即享温暖座舱。',
      items: [
        { key: 'ac', name: '空调调温', value: '26°C' },
        { key: 'driverHeat', name: '主驾座椅加热', value: '中强度' },
        { key: 'passengerHeat', name: '副驾座椅加热', value: '中强度' },
        { key: 'rearDefrost', name: '后窗除雾', value: '' }
      ]
    }
  };
  const AVATARS = [
    { id: 'av1', name: '车主', icon: 'car', cls: 'av-blue' },
    { id: 'av2', name: '夜空', icon: 'moon', cls: 'av-night' },
    { id: 'av3', name: '晨光', icon: 'sun', cls: 'av-sunrise' },
    { id: 'av4', name: '电量', icon: 'bolt', cls: 'av-mint' },
    { id: 'av5', name: '旅程', icon: 'route', cls: 'av-violet' },
    { id: 'av6', name: '钥匙', icon: 'key', cls: 'av-amber' }
  ];
  const AVATAR_MAP = Object.fromEntries(AVATARS.map((a) => [a.id, a]));
  function activeTimesOf(appt) { return appt && Array.isArray(appt.times) ? appt.times.filter((t) => t.active) : []; }
  function fmtDays(days) {
    const list = [...new Set(days || [])].sort((a, b) => a - b);
    if (!list.length) return '未选择';
    if (list.length === 7) return '每天';
    if (list.join(',') === '1,2,3,4,5') return '工作日';
    return list.map((d) => DAY_NAMES[d]).filter(Boolean).join('、');
  }

  const BASE_STATE = {
    online: true,
    syncedAt: 0,
    vehicle: { model: '飞凡 R7', vinTail: '9926', locked: true, bleConnected: true, passiveArmed: true, keySensitivity: 'normal' },
    windows: { fl: 0, fr: 0, rl: 0, rr: 0 },
    trunkOpen: false,
    climate: { power: false, target: 22.0, mode: null, cabin: 24, outside: 18, frontDefrost: false, rearDefrost: false, driverHeat: 0, passengerHeat: 0, driverVent: 0, passengerVent: 0, wheelHeat: false },
    battery: { soc: 78, range: 412, charging: false, chargeLimit: 90, remainMin: 0, soh: 96 },
    telemetry: {
      odometer: 18420, consumption: 15.8, voltage12v: 13.2,
      tires: { fl: 2.4, fr: 2.4, rl: 2.5, rr: 2.5 },
      parked: 'P2 · B2', place: '世纪大道 · 地下车库', parkedMin: 136
    },
    key: { lastAuth: '刚刚' },
    scenes: {
      winter: { active: false, running: false, stop: false, step: 0, total: 4 },
      summer: { active: false, running: false, stop: false, step: 0, total: 3 }
    },
    appointments: {
      winter: {
        enabled: true,
        items: { ac: true, driverHeat: true, passengerHeat: true, rearDefrost: false },
        times: [
          { time: '07:30', days: [1, 2, 3, 4, 5], active: true },
          { time: '17:40', days: [1, 3], active: true },
          { time: '21:00', days: [2, 4, 5], active: true }
        ]
      },
      summer: {
        enabled: false,
        items: { ac: true, driverVent: true, passengerVent: true },
        times: [
          { time: '07:30', days: [1, 2, 3, 4, 5], active: false },
          { time: '17:40', days: [1, 3], active: false },
          { time: '21:00', days: [2, 4, 5], active: false }
        ]
      }
    },
    execLog: [
      { scene: 'winter', date: '今天', time: '07:30', kind: '预约', status: '已完成' },
      { scene: 'winter', date: '昨天', time: '21:00', kind: '预约', status: '已完成' },
      { scene: 'winter', date: '昨天', time: '07:30', kind: '预约', status: '已完成' }
    ],
    prefs: { theme: 'auto', notifications: true, haptics: true, confirmSceneOff: true },
    account: { loggedIn: true, name: 'R7 车主', phone: '13800008826', avatar: { type: 'preset', id: 'av1' } },
    trips: TRIPS
  };

  function makeState(preset) {
    const s = clone(BASE_STATE);
    s.trips = clone(TRIPS);
    s.syncedAt = Date.now() - 6000;
    switch (preset) {
      case 'active':
        s.vehicle.locked = false;
        s.climate = { ...s.climate, power: true, target: 21.0, cabin: 32, outside: 30, driverVent: 2 };
        s.battery.soc = 64; s.battery.range = 338;
        s.syncedAt = Date.now() - 4000;
        break;
      case 'winter':
        s.climate = { ...s.climate, power: true, target: 26.0, cabin: 8, outside: 2, driverHeat: 2, passengerHeat: 2, rearDefrost: true };
        s.battery.soc = 72; s.battery.range = 342;
        s.scenes.winter = { active: true, running: false, stop: false, step: 4, total: 4 };
        s.syncedAt = Date.now() - 5000;
        break;
      case 'warn':
        s.battery.soc = 17; s.battery.range = 88;
        s.telemetry.tires.fl = 1.9;
        s.telemetry.voltage12v = 12.1;
        s.climate.cabin = 26; s.climate.outside = 23;
        s.syncedAt = Date.now() - 8000;
        break;
      case 'offline':
        s.online = false;
        s.vehicle.bleConnected = false;
        s.vehicle.passiveArmed = false;
        s.battery.soc = 63; s.battery.range = 331;
        s.key.lastAuth = '14 分钟前';
        s.syncedAt = Date.now() - (12 * 60 + 8) * 1000;
        break;
      case 'charging':
        s.battery = { soc: 64, range: 338, charging: true, chargeLimit: 90, remainMin: 32, soh: 96 };
        s.syncedAt = Date.now() - 4000;
        break;
      default:
        break;
    }
    return s;
  }

  /* ---------------- 运行态 ---------------- */

  let state = null;
  let epoch = 0;
  let activePreset = 'locked';
  let activeTab = 'control';
  let activeSheet = null;
  let vseg = 'status';
  let tripPeriod = 'today';
  let windowDraft = 'close';
  let modalCfg = null;
  let acPageOpen = false;
  let acTab = 'climate';
  let acDetailScene = null;
  let timeDraft = null;
  let timeWheelTimer = null;
  let avatarPickerOpen = false;
  let climateTask = null;

  const pending = { lock: false, windows: false, trunk: false, climate: false };
  const runtime = { seeking: false, seekEnd: 0, seekRemain: 0, seekTimer: null, seekEntry: null, seekEpoch: 0 };
  let climateSeq = 0;
  let syncing = false;
  let waking = false;
  let suppressClickUntil = 0;
  let toastTimer = null;
  let autoAlertTimer = null;

  const logs = [];
  let logSeq = 0;

  /* ---------------- 元素缓存 ---------------- */

  const el = {};
  function cacheEls() {
    const ids = [
      'phone', 'statusTime', 'presetHint',
      'syncIcon', 'syncIconV', 'onlineDot', 'onlineDotV', 'alertBtn', 'offlineStrip', 'offlineText', 'wakeBtn',
      'rangeNum', 'socLine', 'socFill', 'socPct', 'chargeInline', 'chargeInlineTxt', 'keyBtn', 'carWrap',
      'lastTrip', 'lastTripText', 'heroLog', 'heroLogIc', 'heroLogText', 'heroLogTime',
      'avatarBtn', 'topAvatar', 'accAvatarBtn', 'accAvatarView', 'avatarPicker', 'avatarGrid', 'avatarUploadBtn', 'avatarFile',
      'contextLine', 'contextIcon', 'contextText',
      'tileLock', 'qLockLabel', 'tileWindows', 'qWinLabel', 'tileTrunk', 'qTrunkLabel', 'tileSeek', 'qSeekLabel',
      'scheduleLabel',
      'cabinPanel', 'cabinSched', 'cabinGrid', 'cgAc', 'homeAcLabel', 'homeTempVal', 'cgSummer', 'cgWinter', 'homeSummerState', 'homeWinterState',
      'vCabinTemp', 'vUpdated', 'vCarStage', 'vTireFLWrap', 'vTireFRWrap', 'vTireRLWrap', 'vTireRRWrap', 'vTireFL', 'vTireFR', 'vTireRL', 'vTireRR',
      'energyBar', 'ebState', 'ebStateIc', 'ebStateTxt', 'vRange', 'ebFill',
      'vhOdoVal', 'vhBattery', 'vhBatteryMain', 'vhBatterySub', 'vh12v', 'vh12vMain', 'vh12vSub', 'vhTire', 'vhTireMain', 'vhTireSub',
      'vLinkDoors', 'vDoorText', 'vAcText', 'vPlaceText',
      'acPage', 'acScroll', 'acPagePill', 'acCabinTemp', 'acOutsideTemp', 'acTemp', 'acStatusText',
      'acQuickCool', 'acToggleBtn', 'acToggleLabel', 'acQuickHeat',
      'acHotFront', 'acHotRear', 'acHotHeatDriver', 'acHotHeatPassenger', 'acHotVentDriver', 'acHotVentPassenger',
      'acProgress', 'acpResult',
      'travelListView', 'travelDetailView', 'trCardSummer', 'trCardWinter', 'trPowerSummer', 'trPowerWinter', 'trSummerSummary', 'trWinterSummary',
      'trDetailHero', 'trDetailTitle', 'trDetailDesc', 'trDetailIcon', 'trDetailPowerTitle', 'trDetailPowerSub', 'trDetailSwitch', 'trItems', 'trTimes', 'trAddTime', 'trAddTimeText', 'trRunNow', 'trDetailBack',
      'execLogList', 'opLogList', 'timeSheetTitle', 'timeSheetSub', 'timeDeleteBtn', 'timeActions', 'hourWheel', 'minWheel', 'timePreview',
      'tripBig', 'tripCount', 'tripPer100', 'tripEnergy', 'bars', 'tripList',
      'dock', 'toast', 'toastIc', 'toastText', 'sheetBackdrop', 'logList',
      'keyHero', 'keySheetPill', 'switchPassive', 'keySensLabel', 'keyInfoChannel', 'keyInfoAuth',
      'tireSheetSub', 'tireTagFL', 'tireTagFR', 'tireTagRL', 'tireTagRR', 'tireValFL', 'tireValFR', 'tireValRL', 'tireValRR',
      'doorStatusLock', 'doorStatusWin', 'doorStatusTrunk', 'locSub', 'mapChipText', 'locStay',
      'accountSheet', 'accPhone', 'appearanceValue', 'appearanceIcon', 'switchNotify', 'switchHaptics', 'accKeyState',
      'loginForm', 'loginPhone', 'loginCode', 'sendCodeBtn', 'loginHint', 'loginSubmit', 'tripSheetSub', 'tripDetail',
      'modalLayer', 'modalIcon', 'modalTitle', 'modalBody', 'modalList', 'modalActions'
    ];
    ids.forEach((id) => { el[id] = document.getElementById(id); });
  }

  const sheets = {};
  function cacheSheets() {
    $$('.sheet').forEach((s) => { sheets[s.dataset.sheet] = s; });
  }

  /* ---------------- 小工具 ---------------- */

  function showToast(text, kind = 'info', duration = 1700) {
    el.toastText.textContent = text;
    el.toast.className = 'toast show' + (kind === 'ok' ? ' ok' : kind === 'warn' ? ' warn' : kind === 'err' ? ' err' : '');
    const icon = kind === 'ok' ? 'check' : kind === 'warn' ? 'alert' : kind === 'err' ? 'close' : 'info';
    el.toastIc.querySelector('use')?.setAttribute('href', '#i-' + icon);
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.toast.classList.remove('show'), duration);
  }

  function haptic() {
    if (state?.prefs?.haptics && typeof navigator.vibrate === 'function') {
      try { navigator.vibrate(8); } catch (_) { /* ignore */ }
    }
  }

  function agoText(sec) {
    if (sec < 5) return '刚刚';
    if (sec < 60) return `${sec} 秒前`;
    return `${Math.floor(sec / 60)} 分钟前`;
  }

  function timeHM(d) { return `${pad(d.getHours())}:${pad(d.getMinutes())}`; }
  function timeHMS(d) { return `${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`; }

  function setUse(node, name) {
    const u = node?.querySelector('use');
    if (u) u.setAttribute('href', '#i-' + name);
  }

  function clearClasses(node, names) { names.forEach((n) => node.classList.remove(n)); }

  /* ---------------- 衍生状态 ---------------- */

  function derive() {
    const c = state.climate;
    const cmode = !c.power ? 'none' : (c.mode || (c.target >= c.cabin ? 'heat' : 'cool'));
    const anyHeat = c.driverHeat > 0 || c.passengerHeat > 0 || c.rearDefrost;
    const anyVent = c.driverVent > 0 || c.passengerVent > 0;
    let ambient = 'none';
    if (state.battery.charging) ambient = 'charge';
    else if (c.power) ambient = cmode === 'heat' ? 'warm' : 'cool';
    else if (anyHeat) ambient = 'warm';
    else if (anyVent) ambient = 'cool';

    const openWins = Object.keys(state.windows).filter((k) => state.windows[k] > 0);
    const tireWarn = (v) => v < 2.1 || v > 2.8;
    const warnTires = Object.entries(state.telemetry.tires)
      .map(([k, v]) => ({ k, v, warn: tireWarn(v) }))
      .filter((t) => t.warn);
    const connected = state.online && state.vehicle.bleConnected;
    const keyActive = connected && state.vehicle.passiveArmed;

    const warnings = [];
    if (state.battery.soc <= 20) {
      warnings.push({ kind: 'battery', icon: 'battery', text: '电量偏低', value: `${state.battery.soc}% · ${state.battery.range} km` });
    }
    warnTires.forEach((t) => {
      warnings.push({ kind: 'tire-' + t.k, icon: 'tire', text: `${WIN_NAMES[t.k]}胎压${t.v < 2.1 ? '偏低' : '偏高'}`, value: `${t.v.toFixed(1)} bar` });
    });
    if (state.telemetry.voltage12v < 12.3) {
      warnings.push({ kind: '12v', icon: 'battery12', text: '12V 蓄电池电量偏低', value: `${state.telemetry.voltage12v.toFixed(1)} V` });
    }

    return { cmode, anyHeat, anyVent, ambient, openWins, warnTires, connected, keyActive, warnings };
  }

  /* ---------------- 指令回执 ---------------- */

  function renderLogs() {
    if (!logs.length) {
      el.logList.innerHTML = '<div class="log-empty">点击手机里的车控按钮，这里会显示指令走的通道、下发状态和车辆回执。</div>';
      updateHeroLog();
      renderOpLog();
      return;
    }
    el.logList.innerHTML = logs.slice(0, 6).map((e) => {
      let statusHtml = '<span class="spinner"></span>等待回执';
      if (e.status === 'ok') statusHtml = `${ICON('check')}已确认`;
      if (e.status === 'fail') statusHtml = `${ICON('close')}未确认`;
      const chClass = e.channel === 'BLE' ? 'ble' : e.channel === '云端' ? 'cloud' : '';
      return `<div class="log-item">
        <div class="log-label">${e.label}</div>
        <div class="log-status ${e.status}">${statusHtml}</div>
        <div class="log-meta"><span class="log-channel ${chClass}">${e.channel}</span><span>${timeHMS(e.time)}</span></div>
      </div>`;
    }).join('');
    updateHeroLog();
    renderOpLog();
  }

  function updateHeroLog() {
    if (!state || !el.heroLog) return;
    const latest = logs[0];
    if (latest) {
      el.heroLog.hidden = false;
      el.heroLog.dataset.mode = 'log';
      el.heroLogIc.className = 'hl-ic' + (latest.status === 'ok' ? ' is-ok' : latest.status === 'fail' ? ' is-fail' : ' is-pending');
      el.heroLogIc.innerHTML = latest.status === 'pending' ? '<span class="spinner"></span>' : ICON(latest.status === 'ok' ? 'check' : latest.status === 'fail' ? 'close' : 'info');
      el.heroLogText.textContent = latest.label;
      el.heroLogTime.textContent = timeHMS(latest.time);
      return;
    }
    const appts = state.appointments || {};
    let best = null;
    ['summer', 'winter'].forEach((name) => {
      const a = appts[name];
      if (!a || !a.enabled) return;
      activeTimesOf(a).forEach((t) => { if (!best || t.time < best.time) best = { time: t.time, scene: name }; });
    });
    if (best) {
      el.heroLog.hidden = false;
      el.heroLog.dataset.mode = 'schedule';
      el.heroLogIc.className = 'hl-ic is-schedule';
      el.heroLogIc.innerHTML = ICON('calendar');
      el.heroLogText.textContent = `智能出行 · ${TRAVEL_DEFS[best.scene].name} 已预约`;
      el.heroLogTime.textContent = best.time;
    } else {
      el.heroLog.hidden = true;
    }
  }

  function renderOpLog() {
    if (!el.opLogList) return;
    if (!logs.length) {
      el.opLogList.innerHTML = '<div class="log-empty">还没有操作记录。解锁、开空调或调节座椅后，这里会显示最近的指令和回执。</div>';
      return;
    }
    el.opLogList.innerHTML = logs.slice(0, 12).map((e) => {
      let statusHtml = '<span class="spinner"></span>等待回执';
      if (e.status === 'ok') statusHtml = `${ICON('check')}已确认`;
      if (e.status === 'fail') statusHtml = `${ICON('close')}未确认`;
      const chClass = e.channel === 'BLE' ? 'ble' : e.channel === '云端' ? 'cloud' : '';
      return `<div class="log-item">
        <div class="log-label">${e.label}</div>
        <div class="log-status ${e.status}">${statusHtml}</div>
        <div class="log-meta"><span class="log-channel ${chClass}">${e.channel}</span><span>${timeHMS(e.time)}</span></div>
      </div>`;
    }).join('');
  }

  function logStart(key, label, channel, status = 'pending') {
    const now = Date.now();
    const last = logs[0];
    if (last && last.key === key && now - last.at < 1500) {
      last.label = label; last.channel = channel; last.status = status; last.at = now; last.time = new Date(now);
      renderLogs();
      return last;
    }
    const entry = { id: ++logSeq, key, label, channel, status, at: now, time: new Date(now) };
    logs.unshift(entry);
    if (logs.length > 14) logs.pop();
    renderLogs();
    return entry;
  }

  function logDone(entry, status = 'ok', label = null) {
    if (!entry) return;
    entry.status = status;
    if (label) entry.label = label;
    renderLogs();
  }

  /* ---------------- 居中弹窗 ---------------- */

  function openModal(cfg) {
    modalCfg = cfg;
    el.modalIcon.className = 'modal-icon' + (cfg.tone ? ' ' + cfg.tone : '');
    el.modalIcon.innerHTML = ICON(cfg.icon || 'info');
    el.modalTitle.textContent = cfg.title || '';
    el.modalBody.innerHTML = cfg.body || '';
    if (cfg.items && cfg.items.length) {
      el.modalList.style.display = 'flex';
      el.modalList.innerHTML = cfg.items.map((it) => `<div class="modal-item${it.warn ? ' warn' : ''}">${ICON(it.icon || 'info')}<span>${it.text}</span>${it.value ? `<span class="mi-val">${it.value}</span>` : ''}</div>`).join('');
    } else {
      el.modalList.style.display = 'none';
      el.modalList.innerHTML = '';
    }
    el.modalActions.innerHTML = '';
    const actions = cfg.actions || [];
    actions.forEach((act) => {
      let btn;
      if (act.hold) {
        btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'hold-btn';
        btn.innerHTML = `<span class="hold-fill"></span><span class="hold-label">${ICON(act.icon || 'unlock')}<span>${act.label}</span></span>`;
        bindHold(btn, 640, () => true, () => { if (act.onClick) act.onClick(); });
      } else {
        btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'btn ' + (act.kind || 'ghost');
        btn.textContent = act.label;
        if (act.onClick) btn.addEventListener('click', act.onClick);
      }
      el.modalActions.appendChild(btn);
    });
    el.modalActions.classList.toggle('single', actions.length <= 1);
    el.modalLayer.classList.add('open');
    el.modalLayer.setAttribute('aria-hidden', 'false');
    el.phone.classList.add('modal-open');
  }

  function closeModal() {
    if (!modalCfg) return;
    modalCfg = null;
    el.modalLayer.classList.remove('open');
    el.modalLayer.setAttribute('aria-hidden', 'true');
    el.phone.classList.remove('modal-open');
  }

  function openWarningsModal() {
    const d = derive();
    if (!d.warnings.length) { showToast('车况正常', 'ok'); return; }
    openModal({
      icon: 'alert', tone: 'warn', title: '车辆需要关注',
      items: d.warnings.map((w) => ({ icon: w.icon, text: w.text, value: w.value, warn: true })),
      actions: [
        { label: '稍后', kind: 'ghost', onClick: closeModal },
        { label: '查看车辆', kind: 'primary', onClick: () => { closeModal(); setTab('vehicle'); setVehicleSeg('status'); } }
      ]
    });
  }

  function openOfflineModal() {
    const ago = Math.max(0, Math.floor((Date.now() - state.syncedAt) / 1000));
    openModal({
      icon: 'wifi-off', tone: 'warn', title: '车辆离线',
      body: `最后同步于 ${agoText(ago)}，远程控制暂不可用。`,
      actions: [
        { label: '稍后', kind: 'ghost', onClick: closeModal },
        { label: '唤醒车辆', kind: 'primary', onClick: () => { closeModal(); wakeUp(); } }
      ]
    });
  }

  function openTrunkDialog() {
    if (pending.trunk) return;
    if (!ensureOnline()) return;
    if (state.trunkOpen) { showToast('后备箱已打开，请到车旁关闭', 'warn'); return; }
    openModal({
      icon: 'trunk', title: '打开后备箱？',
      body: '确认周围无人、上方无障碍。远程仅支持开启，需到车旁关闭。',
      actions: [
        { label: '取消', kind: 'ghost', onClick: closeModal },
        { label: '按住打开', kind: 'primary', icon: 'unlock', hold: true, onClick: () => { closeModal(); confirmOpenTrunk(); } }
      ]
    });
  }

  function openLogoutDialog() {
    openModal({
      icon: 'logout', tone: 'danger', title: '退出登录？',
      body: '退出后需重新获取验证码登录。',
      actions: [
        { label: '取消', kind: 'ghost', onClick: closeModal },
        { label: '退出登录', kind: 'primary', onClick: () => { closeModal(); doLogout(); } }
      ]
    });
  }

  /* ---------------- 主题 ---------------- */

  function actualThemeFor(mode) {
    if (mode === 'light' || mode === 'dark') return mode;
    const h = new Date().getHours();
    return (h >= 6 && h < 18) ? 'light' : 'dark';
  }

  function applyTheme(mode) {
    if (!state) return;
    state.prefs.theme = mode;
    const actual = actualThemeFor(mode);
    document.documentElement.dataset.theme = actual;
    const meta = $('meta[name="theme-color"]');
    if (meta) meta.setAttribute('content', actual === 'dark' ? '#070A0F' : '#F2F4F7');
    $$('[data-theme-set]').forEach((b) => b.classList.toggle('active', b.dataset.themeSet === mode));
    if (el.appearanceValue) {
      el.appearanceValue.textContent = mode === 'auto' ? `跟随时间 · ${actual === 'dark' ? '夜间' : '日间'}` : APPEARANCE_NAMES[mode];
    }
    if (el.appearanceIcon) setUse(el.appearanceIcon, mode === 'auto' ? 'auto' : mode === 'light' ? 'sun' : 'moon');
    if (el.presetHint) {
      el.presetHint.textContent = mode === 'auto'
        ? '主题跟随时间：06:00–18:00 浅色，其余夜间深色'
        : `当前手动预览：${APPEARANCE_NAMES[mode]}（不跟随时间）`;
    }
  }

  function cycleAppearanceFromApp() {
    const order = ['auto', 'light', 'dark'];
    const next = order[(order.indexOf(state.prefs.theme) + 1) % order.length];
    applyTheme(next);
    showToast(`外观：${APPEARANCE_NAMES[next]}`, 'info');
  }

  /* ---------------- 时钟与同步 ---------------- */

  function updateClock() {
    if (el.statusTime) el.statusTime.textContent = timeHM(new Date());
  }

  function updateSyncLabels() {
    if (!state) return;
    const ago = Math.max(0, Math.floor((Date.now() - state.syncedAt) / 1000));
    el.offlineText.textContent = `车辆离线 · ${agoText(ago)}`;
  }

  function setSyncing(on) {
    [el.syncIcon, el.syncIconV].forEach((n) => n && n.classList.toggle('spin', on));
  }

  function tick() {
    if (!state) return;
    updateSyncLabels();
    if (state.prefs.theme === 'auto') {
      const actual = actualThemeFor('auto');
      if (document.documentElement.dataset.theme !== actual) applyTheme('auto');
    }
  }

  /* ---------------- 动画辅助 ---------------- */

  function sheen() {
    if (!el.carWrap) return;
    el.carWrap.classList.remove('sheen');
    void el.carWrap.offsetWidth;
    el.carWrap.classList.add('sheen');
  }

  function retriggerCar() {
    if (!el.carWrap) return;
    el.carWrap.classList.remove('enter');
    void el.carWrap.offsetWidth;
    el.carWrap.classList.add('enter');
  }

  /* ---------------- 页面切换 / 弹层 ---------------- */

  function syncScrollState() {
    const s = $('.screen.active');
    el.phone?.classList.toggle('is-scrolled', !!s && s.scrollTop > 6);
  }

  function setTab(tab) {
    if (acPageOpen) closePage('ac');
    activeTab = tab;
    $$('.screen').forEach((s) => s.classList.toggle('active', s.dataset.screen === tab));
    el.dock.dataset.active = tab;
    $$('.dock-btn').forEach((b) => {
      const on = b.dataset.tab === tab;
      b.classList.toggle('active', on);
      b.setAttribute('aria-current', on ? 'page' : 'false');
    });
    if (tab === 'vehicle') updateUI();
    if (tab === 'control') retriggerCar();
    syncScrollState();
  }

  function setVehicleSeg(seg) {
    vseg = seg;
    $$('.seg-tab').forEach((b) => {
      const on = b.dataset.vseg === seg;
      b.classList.toggle('active', on);
      b.setAttribute('aria-selected', String(on));
    });
    $$('.vehicle-pane').forEach((p) => p.classList.toggle('active', p.dataset.pane === seg));
    if (seg === 'trips') updateTrips();
  }

  function openSheet(name) {
    if (!sheets[name]) return;
    activeSheet = name;
    Object.entries(sheets).forEach(([key, sheet]) => {
      const on = key === name;
      sheet.classList.toggle('open', on);
      sheet.setAttribute('aria-hidden', String(!on));
      if (on) sheet.scrollTop = 0;
    });
    el.sheetBackdrop.classList.add('open');
    el.phone.classList.add('sheet-open');
    if (name === 'windows') windowDraft = windowChoiceFromState();
    if (name === 'account') {
      const scroller = $('.account-scroll');
      if (scroller) scroller.scrollTop = 0;
      avatarPickerOpen = false;
    }
    if (name === 'key' || name === 'windows' || name === 'time' || name === 'execLog' || name === 'opLog' || name === 'tire' || name === 'location') updateUI();
  }

  function closeSheet() {
    if (!activeSheet) return;
    activeSheet = null;
    Object.values(sheets).forEach((sheet) => {
      sheet.classList.remove('open');
      sheet.setAttribute('aria-hidden', 'true');
    });
    el.sheetBackdrop.classList.remove('open');
    el.phone.classList.remove('sheet-open');
    syncScrollState();
  }

  /* 全屏二级页：智慧空调 / 智慧出行两个 tab */
  function setAcTab(tab) {
    acTab = tab === 'travel' ? 'travel' : 'climate';
    acDetailScene = null;
    $$('.ac-tab').forEach((b) => {
      const on = b.dataset.acTab === acTab;
      b.classList.toggle('active', on);
      b.setAttribute('aria-selected', String(on));
    });
    $$('.ac-page .ac-pane').forEach((pane) => pane.classList.toggle('active', pane.dataset.acPane === acTab));
    if (el.acScroll) el.acScroll.scrollTop = 0;
    updateUI();
  }

  function openPage(name, tab = 'climate') {
    if (name !== 'ac') return;
    if (activeSheet) closeSheet();
    acPageOpen = true;
    el.acPage.classList.add('open');
    el.acPage.setAttribute('aria-hidden', 'false');
    el.phone.classList.add('page-open');
    setAcTab(tab);
  }

  function closePage(name) {
    if (name && name !== 'ac') return;
    if (!acPageOpen) return;
    acPageOpen = false;
    el.acPage.classList.remove('open');
    el.acPage.setAttribute('aria-hidden', 'true');
    el.phone.classList.remove('page-open');
  }

  /* ---------------- 车控指令 ---------------- */

  function ensureOnline() {
    if (!state.online) {
      openOfflineModal();
      return false;
    }
    return true;
  }

  function clearActiveScenes() {
    state.scenes.winter.active = false;
    state.scenes.summer.active = false;
  }

  function manualClimateGuard() {
    if (!ensureOnline()) return false;
    if (state.scenes.winter.running || state.scenes.summer.running) {
      showToast('备车执行中', 'info');
      return false;
    }
    return true;
  }

  function applyClimate(patch, label, toastText = null, logKey = 'general', duration = 480, progressText = null) {
    if (!manualClimateGuard()) return false;
    clearActiveScenes();
    Object.assign(state.climate, patch);
    pending.climate = true;
    climateTask = { result: progressText || `${label}，请耐心等候…` };
    const token = epoch;
    const mySeq = ++climateSeq;
    const entry = logStart('climate-' + logKey, label, '云端', 'pending');
    updateUI();
    setTimeout(() => {
      if (token !== epoch) return;
      state.syncedAt = Date.now();
      logDone(entry, 'ok');
      if (mySeq !== climateSeq) return;
      pending.climate = false;
      climateTask = null;
      updateUI();
      if (toastText) showToast(toastText, 'ok');
    }, duration);
    return true;
  }

  function tempStep(delta) {
    if (state.scenes.winter.running || state.scenes.summer.running) { showToast('备车执行中', 'info'); return; }
    if (!ensureOnline()) return;
    const cur = state.climate.target;
    const next = clamp(Math.round((cur + delta) * 2) / 2, 18, 32);
    if (next === cur) { showToast(delta < 0 ? '最低 18°C' : '最高 32°C', 'warn'); return; }
    const wasOff = !state.climate.power;
    applyClimate({ target: next, power: true, mode: null }, `空调温度 ${next.toFixed(1)}°C${wasOff ? ' · 开启' : ''}`, null, 'temp', 460, `温度调节至 ${next.toFixed(1)}°C，请稍候…`);
    haptic();
  }

  function toggleAC() {
    const next = !state.climate.power;
    const c = state.climate;
    const label = next ? `空调开启 · ${c.target.toFixed(1)}°C` : '空调关闭';
    const progress = next ? '空调开启中，请耐心等候…' : '空调关闭中，请耐心等候…';
    if (applyClimate({ power: next, mode: next ? c.mode : null }, label, next ? '空调开启成功 · 约 10 分钟后自动关闭' : '空调已关闭', 'ac', 1000, progress)) haptic();
  }

  function quickClimate(mode) {
    if (state.scenes.winter.running || state.scenes.summer.running) { showToast('备车执行中', 'info'); return; }
    if (!ensureOnline()) return;
    const target = mode === 'cool' ? 18 : 32;
    const label = mode === 'cool' ? `快速降温 · ${target.toFixed(1)}°C` : `快速升温 · ${target.toFixed(1)}°C`;
    const progress = mode === 'cool' ? '空调开启中，正在快速降温…' : '空调开启中，正在快速升温…';
    const toast = mode === 'cool' ? '快速降温已开启 · 约 10 分钟后自动关闭' : '快速升温已开启 · 约 10 分钟后自动关闭';
    if (applyClimate({ power: true, target, mode }, label, toast, mode === 'cool' ? 'quick-cool' : 'quick-heat', 1000, progress)) haptic();
  }

  function toggleDefrost() {
    const next = !state.climate.rearDefrost;
    if (applyClimate({ rearDefrost: next }, `后窗除雾${next ? '开启' : '关闭'}`, `后窗除雾${next ? '已开启' : '已关闭'}`, 'defrost', 520)) haptic();
  }

  function toggleFrontDefrost() {
    const next = !state.climate.frontDefrost;
    if (applyClimate({ frontDefrost: next }, `前风挡除雾${next ? '开启' : '关闭'}`, `前风挡除雾${next ? '已开启' : '已关闭'}`, 'front-defrost', 520)) haptic();
  }

  function setLevel(seat, kind, level) {
    const seatName = seat === 'driver' ? '主驾' : '副驾';
    const kindName = kind === 'heat' ? '加热' : '通风';
    const patch = {};
    patch[seat + (kind === 'heat' ? 'Heat' : 'Vent')] = level;
    if (level > 0) patch[seat + (kind === 'heat' ? 'Vent' : 'Heat')] = 0;
    if (applyClimate(patch, `${seatName}${kindName} ${level ? level + ' 档' : '关闭'}`, `${seatName}${kindName} ${level ? level + ' 档' : '已关闭'}`, `${seat}-${kind}`, 420)) haptic();
  }

  function cycleSeatLevel(seat, kind) {
    if (state.scenes.winter.running || state.scenes.summer.running) { showToast('备车执行中', 'info'); return; }
    const cur = kind === 'heat' ? state.climate[seat + 'Heat'] : state.climate[seat + 'Vent'];
    setLevel(seat, kind, (cur + 1) % 4);
  }

  /* ----- 车锁 ----- */

  function triggerUnlock() {
    if (pending.lock || !ensureOnline()) return;
    const token = epoch;
    const channel = state.vehicle.bleConnected ? 'BLE' : '云端';
    pending.lock = true;
    const entry = logStart('lock', '解锁车辆', channel, 'pending');
    updateUI();
    setTimeout(() => {
      if (token !== epoch) return;
      pending.lock = false;
      state.vehicle.locked = false;
      state.key.lastAuth = '刚刚';
      state.syncedAt = Date.now();
      logDone(entry, 'ok');
      updateUI();
      sheen();
      haptic();
      showToast(`已解锁 · ${channel === 'BLE' ? '蓝牙' : '云端'}`, 'ok');
    }, 680);
  }

  function triggerLock() {
    if (pending.lock || !ensureOnline()) return;
    const token = epoch;
    const channel = state.vehicle.bleConnected ? 'BLE' : '云端';
    pending.lock = true;
    const entry = logStart('lock', '上锁车辆', channel, 'pending');
    updateUI();
    setTimeout(() => {
      if (token !== epoch) return;
      pending.lock = false;
      state.vehicle.locked = true;
      state.syncedAt = Date.now();
      logDone(entry, 'ok');
      updateUI();
      haptic();
      showToast(`已上锁 · ${channel === 'BLE' ? '蓝牙' : '云端'}`, 'ok');
    }, 620);
  }

  /* ----- 车窗 ----- */

  function sendWindows(patch, label, toastText) {
    if (pending.windows) { showToast('指令下发中', 'info'); return; }
    if (!ensureOnline()) return;
    const token = epoch;
    pending.windows = true;
    const entry = logStart('windows', label, '云端', 'pending');
    updateUI();
    setTimeout(() => {
      if (token !== epoch) return;
      pending.windows = false;
      Object.assign(state.windows, patch);
      state.syncedAt = Date.now();
      logDone(entry, 'ok');
      updateUI();
      haptic();
      showToast(toastText, 'ok');
    }, 560);
  }

  function windowSummary(d) {
    const open = d.openWins;
    if (!open.length) return '车窗已关';
    if (open.length === 4 && open.every((k) => state.windows[k] === 1)) return '车窗通风';
    if (open.length === 4 && open.every((k) => state.windows[k] === 2)) return '车窗全开';
    if (open.length === 1) return `${WIN_NAMES[open[0]]}${state.windows[open[0]] === 1 ? '通风' : '未关'}`;
    return '车窗未关';
  }

  function windowChoiceFromState() {
    const vals = Object.values(state.windows);
    if (vals.every((v) => v === 0)) return 'close';
    if (vals.every((v) => v === 2)) return 'open';
    return 'vent';
  }

  function applyWindowChoice(choice) {
    if (pending.windows) return;
    if (choice === 'open') sendWindows({ fl: 2, fr: 2, rl: 2, rr: 2 }, '全部车窗打开', '全部车窗已打开');
    else if (choice === 'vent') sendWindows({ fl: 1, fr: 1, rl: 1, rr: 1 }, '全部车窗通风', '全部车窗已通风');
    else sendWindows({ fl: 0, fr: 0, rl: 0, rr: 0 }, '全部车窗关闭', '全部车窗已关闭');
  }

  /* ----- 后备箱 ----- */

  function confirmOpenTrunk() {
    if (pending.trunk || !ensureOnline()) return;
    const token = epoch;
    const channel = state.vehicle.bleConnected ? 'BLE' : '云端';
    pending.trunk = true;
    const entry = logStart('trunk', '打开后备箱', channel, 'pending');
    updateUI();
    setTimeout(() => {
      if (token !== epoch) return;
      pending.trunk = false;
      state.trunkOpen = true;
      state.syncedAt = Date.now();
      logDone(entry, 'ok');
      updateUI();
      haptic();
      showToast('后备箱已打开 · 请到车旁关闭', 'ok');
    }, 680);
  }

  /* ----- 寻车 ----- */

  function endSeek(reason) {
    clearInterval(runtime.seekTimer);
    runtime.seekTimer = null;
    const was = runtime.seeking;
    runtime.seeking = false;
    runtime.seekRemain = 0;
    if (was && runtime.seekEntry) {
      if (reason === 'manual') logDone(runtime.seekEntry, 'ok', '停止寻车');
      else if (reason === 'preset') logDone(runtime.seekEntry, 'ok', '寻车已取消');
      else logDone(runtime.seekEntry, 'ok', '寻车 · 闪灯 + 鸣笛');
      runtime.seekEntry = null;
    }
    if (reason === 'complete') { updateUI(); showToast('寻车结束', 'ok'); }
    else if (reason === 'manual') { updateUI(); showToast('已停止寻车', 'ok'); }
    else if (reason === 'preset') updateUI();
  }

  function toggleSeek() {
    if (runtime.seeking) { endSeek('manual'); return; }
    if (!ensureOnline()) return;
    runtime.seeking = true;
    runtime.seekEnd = Date.now() + 3000;
    runtime.seekRemain = 3;
    runtime.seekEpoch = epoch;
    runtime.seekEntry = logStart('seek', '寻车 · 闪灯 + 鸣笛', state.vehicle.bleConnected ? 'BLE' : '云端', 'pending');
    updateUI();
    haptic();
    showToast('寻车中 · 3 秒', 'info');
    clearInterval(runtime.seekTimer);
    runtime.seekTimer = setInterval(() => {
      if (!runtime.seeking) return;
      if (runtime.seekEpoch !== epoch) { endSeek('preset'); return; }
      const rem = Math.max(0, Math.ceil((runtime.seekEnd - Date.now()) / 1000));
      if (rem <= 0) { endSeek('complete'); return; }
      if (rem !== runtime.seekRemain) { runtime.seekRemain = rem; updateUI(); }
    }, 100);
  }

  /* ----- 备车场景 ----- */

  function runScene(name) {
    const job = state.scenes[name];
    const conf = SCENES[name];
    if (job.running) return;
    if (!ensureOnline()) return;

    if (job.active) {
      const token = epoch;
      job.running = true; job.stop = true; job.step = 0;
      const entry = logStart('scene-' + name, `关闭 · ${conf.label}`, '云端', 'pending');
      updateUI();
      setTimeout(() => {
        if (token !== epoch) return;
        Object.assign(state.climate, conf.offPatch);
        job.running = false; job.stop = false; job.active = false; job.step = 0;
        state.syncedAt = Date.now();
        logDone(entry, 'ok', `${conf.label} · 已关闭`);
        updateUI();
        showToast(`${conf.label}已关闭`, 'ok');
      }, 560);
      return;
    }

    const otherName = name === 'winter' ? 'summer' : 'winter';
    if (state.scenes[otherName].active) state.scenes[otherName].active = false;
    climateSeq += 1;
    pending.climate = false;
    climateTask = null;

    const token = epoch;
    job.running = true; job.stop = false; job.step = 0; job.active = false;
    const entry = logStart('scene-' + name, `备车 · ${conf.label}`, '云端', 'pending');
    updateUI();
    showToast(`正在备车 · ${conf.label}`, 'info');

    let i = 0;
    const next = () => {
      if (token !== epoch) return;
      if (i >= conf.steps.length) {
        job.running = false; job.active = true; job.step = conf.total;
        state.syncedAt = Date.now();
        state.execLog.unshift({ scene: name, date: '今天', time: timeHM(new Date()), kind: '手动', status: '已完成' });
        logDone(entry, 'ok', `${conf.label} · 已开启`);
        updateUI();
        sheen();
        haptic();
        showToast(`${conf.label}已开启`, 'ok');
        return;
      }
      Object.assign(state.climate, conf.steps[i].patch);
      i += 1;
      job.step = i;
      entry.label = `备车 · ${conf.label} ${i}/${conf.total}`;
      renderLogs();
      updateUI();
      setTimeout(next, 285);
    };
    setTimeout(next, 250);
  }

  /* ----- 同步 / 唤醒 ----- */

  function manualSync() {
    if (syncing) return;
    if (!state.online) { wakeUp(); return; }
    syncing = true;
    setSyncing(true);
    const token = epoch;
    const entry = logStart('sync', '同步车况', '云端', 'pending');
    setTimeout(() => {
      if (token !== epoch) { syncing = false; setSyncing(false); return; }
      syncing = false;
      setSyncing(false);
      state.syncedAt = Date.now();
      logDone(entry, 'ok');
      updateUI();
      showToast('车况已更新', 'ok');
    }, 650);
  }

  function resetWakeButton() {
    if (!el.wakeBtn) return;
    el.wakeBtn.disabled = false;
    el.wakeBtn.innerHTML = '唤醒';
  }

  function wakeUp() {
    if (waking) return;
    if (state.online) { if (!syncing) manualSync(); return; }
    waking = true;
    el.wakeBtn.disabled = true;
    el.wakeBtn.innerHTML = '<span class="spinner"></span>唤醒中';
    const token = epoch;
    const entry = logStart('wake', '唤醒车辆', '云端', 'pending');
    setTimeout(() => {
      if (token !== epoch) return;
      waking = false;
      state.online = true;
      state.vehicle.bleConnected = true;
      state.vehicle.passiveArmed = true;
      state.key.lastAuth = '刚刚';
      state.syncedAt = Date.now();
      activePreset = 'custom';
      $$('.preset').forEach((p) => p.classList.remove('active'));
      logDone(entry, 'ok', '唤醒车辆');
      resetWakeButton();
      updateUI();
      sheen();
      showToast('车辆已唤醒', 'ok');
    }, 1400);
  }

  /* ---------------- 预设切换 ---------------- */

  function applyPreset(name, opts = {}) {
    epoch += 1;
    climateSeq += 1;
    clearTimeout(autoAlertTimer);
    if (runtime.seekTimer) clearInterval(runtime.seekTimer);
    runtime.seekTimer = null;
    runtime.seeking = false;
    runtime.seekEntry = null;
    runtime.seekRemain = 0;

    const keep = state ? {
      prefs: clone(state.prefs),
      account: clone(state.account),
      sensitivity: state.vehicle.keySensitivity
    } : null;

    Object.keys(pending).forEach((k) => { pending[k] = false; });
    climateTask = null;
    timeDraft = null;
    acDetailScene = null;
    logs.length = 0;
    syncing = false;
    setSyncing(false);
    waking = false;
    resetWakeButton();

    state = makeState(name);
    if (keep) {
      state.prefs = keep.prefs;
      state.account = keep.account;
      state.vehicle.keySensitivity = keep.sensitivity || 'normal';
    }
    activePreset = name;
    $$('.preset').forEach((p) => p.classList.toggle('active', p.dataset.preset === name));
    closeSheet();
    closeModal();
    renderLogs();
    applyTheme(state.prefs.theme);
    updateUI();
    retriggerCar();

    const token = epoch;
    if (!opts.silent) {
      if (name === 'warn' || name === 'offline') {
        autoAlertTimer = setTimeout(() => {
          if (token !== epoch) return;
          if (activeSheet || modalCfg) return;
          if (name === 'warn') openWarningsModal();
          else openOfflineModal();
        }, 520);
      } else {
        showToast(`已切换到「${PRESET_NAMES[name] || name}」`, 'info', 1400);
      }
    }
  }

  /* ---------------- 长按 ---------------- */

  function bindHold(node, ms, canStart, onComplete) {
    let timer = null;
    let holding = false;
    const cancel = () => {
      if (timer) clearTimeout(timer);
      timer = null;
      if (holding) { holding = false; node.classList.remove('holding'); }
    };
    const start = (e) => {
      if (e.button !== undefined && e.button !== 0) return;
      if (!canStart()) return;
      holding = true;
      node.classList.add('holding');
      timer = setTimeout(() => {
        timer = null; holding = false;
        node.classList.remove('holding');
        onComplete();
      }, ms);
    };
    node.addEventListener('pointerdown', start);
    node.addEventListener('pointerup', cancel);
    node.addEventListener('pointercancel', cancel);
    node.addEventListener('pointerleave', cancel);
    window.addEventListener('blur', cancel);
    node.addEventListener('contextmenu', (e) => e.preventDefault());
    return { cancel };
  }

  /* ---------------- 登录 ---------------- */

  let codeTimer = null;
  let codeLeft = 0;

  function stopCodeCountdown() {
    clearInterval(codeTimer);
    codeTimer = null;
    codeLeft = 0;
    if (el.sendCodeBtn) { el.sendCodeBtn.disabled = false; el.sendCodeBtn.textContent = '获取验证码'; }
  }

  function sendCode() {
    const phone = (el.loginPhone?.value || '').replace(/\D/g, '');
    if (phone.length !== 11) { el.loginHint.textContent = '请输入 11 位手机号'; el.loginHint.classList.add('err'); return; }
    if (codeLeft > 0) return;
    el.loginHint.classList.remove('err');
    el.loginHint.textContent = '验证码已发送，演示可填任意 6 位';
    showToast('验证码已发送', 'ok');
    codeLeft = 60;
    el.sendCodeBtn.disabled = true;
    el.sendCodeBtn.textContent = `${codeLeft}s 后重发`;
    clearInterval(codeTimer);
    codeTimer = setInterval(() => {
      codeLeft -= 1;
      if (codeLeft <= 0) { stopCodeCountdown(); return; }
      el.sendCodeBtn.textContent = `${codeLeft}s 后重发`;
    }, 1000);
  }

  function submitLogin(e) {
    if (e) e.preventDefault();
    const phone = (el.loginPhone.value || '').replace(/\D/g, '');
    const code = (el.loginCode.value || '').replace(/\D/g, '');
    if (phone.length !== 11) { el.loginHint.textContent = '请输入 11 位手机号'; el.loginHint.classList.add('err'); el.loginPhone.focus(); return; }
    if (code.length !== 6) { el.loginHint.textContent = '请输入 6 位验证码'; el.loginHint.classList.add('err'); el.loginCode.focus(); return; }
    if (el.loginSubmit.classList.contains('loading')) return;
    el.loginHint.classList.remove('err');
    el.loginHint.textContent = '正在登录…';
    el.loginSubmit.classList.add('loading');
    el.loginSubmit.querySelector('.btn-text').textContent = '登录中';
    setTimeout(() => {
      el.loginSubmit.classList.remove('loading');
      el.loginSubmit.querySelector('.btn-text').textContent = '登录';
      state.account.loggedIn = true;
      state.account.phone = phone;
      state.account.name = 'R7 车主';
      stopCodeCountdown();
      el.loginCode.value = '';
      el.loginHint.textContent = '演示环境：验证码可输入任意 6 位数字';
      updateUI();
      showToast('登录成功', 'ok');
    }, 720);
  }

  function doLogout() {
    state.account.loggedIn = false;
    stopCodeCountdown();
    el.loginHint.classList.remove('err');
    el.loginHint.textContent = '演示环境：验证码可输入任意 6 位数字';
    updateUI();
    const scroller = $('.account-scroll');
    if (scroller) scroller.scrollTop = 0;
    showToast('已退出登录', 'info');
  }

  /* ---------------- UI：首页 ---------------- */

  function updateContext(d) {
    // 位置固定显示在顶栏；充电信息放到续航区下方，两者不再共用同一个位置
    clearClasses(el.contextLine, ['warn', 'mint']);
    setUse(el.contextIcon, 'pin');
    el.contextText.textContent = `${state.telemetry.place.split(' · ')[0]} · ${state.telemetry.parked} 层`;
  }

  function updateHome(d) {
    const b = state.battery;
    const v = state.vehicle;
    const c = state.climate;
    const t = state.telemetry;

    // 顶栏下方：上一次行程摘要，点按进入行程详情
    const lastTrip = state.trips[0];
    if (lastTrip) {
      el.lastTrip.hidden = false;
      el.lastTripText.textContent = `上次行程 · ${lastTrip.date} ${lastTrip.start} · ${lastTrip.km.toFixed(1)} km`;
    } else {
      el.lastTrip.hidden = true;
    }

    // Hero 续航
    el.rangeNum.textContent = b.range;
    el.socPct.textContent = `${b.soc}%`;
    el.socFill.style.width = `${b.soc}%`;
    el.socFill.className = 'soc-fill' + (b.charging ? ' is-charge' : b.soc <= 15 ? ' is-critical' : b.soc <= 20 ? ' is-low' : '');
    el.socLine.classList.toggle('is-charging', b.charging);
    el.chargeInline.hidden = !b.charging;
    if (b.charging) el.chargeInlineTxt.textContent = `充电中 · 约 ${b.remainMin} 分钟`;

    // 数字钥匙按钮
    clearClasses(el.keyBtn, ['is-active', 'is-off', 'is-warn']);
    if (d.keyActive) el.keyBtn.classList.add('is-active');
    else if (!state.online) el.keyBtn.classList.add('is-off', 'is-warn');
    else el.keyBtn.classList.add('is-off');

    updateContext(d);

    // 快捷四键：图标 + 状态文字（车门已锁 / 车窗已关 / 后备箱已关 / 寻车）
    const winCount = d.openWins.length;
    const winTxt = windowSummary(d);

    el.tileLock.classList.toggle('is-unlocked', !v.locked);
    el.tileLock.classList.toggle('is-pending', pending.lock);
    setQuickTone(el.tileLock, !v.locked ? 'accent' : null);
    el.qLockLabel.textContent = v.locked ? '车门已锁' : '车门已解锁';
    el.tileLock.setAttribute('aria-label', v.locked ? '车门已锁，长按解锁' : '车门已解锁，点按上锁');

    el.tileWindows.classList.toggle('is-pending', pending.windows);
    setQuickTone(el.tileWindows, winCount > 0 ? 'cool' : null);
    el.qWinLabel.textContent = winTxt;
    el.tileWindows.setAttribute('aria-label', `${winTxt}，点按选择全关、透气或全开`);

    el.tileTrunk.classList.toggle('is-pending', pending.trunk);
    setQuickTone(el.tileTrunk, state.trunkOpen ? 'warm' : null);
    el.qTrunkLabel.textContent = state.trunkOpen ? '后备箱已开' : '后备箱已关';
    el.tileTrunk.setAttribute('aria-label', state.trunkOpen ? '后备箱已打开' : '后备箱已关，点按打开');

    setQuickTone(el.tileSeek, runtime.seeking ? 'accent' : null);
    el.qSeekLabel.textContent = runtime.seeking ? '寻车中' : '寻车';
    el.tileSeek.setAttribute('aria-label', runtime.seeking ? '正在寻车，点按停止' : '寻车，闪灯鸣笛');

    // 智慧空调摘要：参考原生 App 的四列（空调状态 / 目标温度 / 夏日出行 / 冬日出行）
    const panel = el.cabinPanel;
    clearClasses(panel, ['is-cool', 'is-warm', 'is-pending']);
    panel.classList.toggle('is-pending', pending.climate);
    if (c.power) panel.classList.add(d.cmode === 'cool' ? 'is-cool' : 'is-warm');
    el.cgAc.classList.toggle('is-on', c.power);
    el.homeAcLabel.textContent = pending.climate ? '下发中…' : c.power ? '空调已开' : '空调已关';
    el.homeTempVal.textContent = c.power ? `${c.target.toFixed(1)}°C` : '--';

    const appts = state.appointments;
    [['summer', el.cgSummer, el.homeSummerState], ['winter', el.cgWinter, el.homeWinterState]].forEach(([name, node, stateNode]) => {
      const job = state.scenes[name];
      const scheduled = state.online && appts[name].enabled && activeTimesOf(appts[name]).length > 0;
      node.classList.toggle('is-on', job.active && !job.running);
      node.classList.toggle('is-running', job.running);
      node.classList.toggle('is-scheduled', !job.running && !job.active && scheduled);
      if (job.running) stateNode.textContent = job.stop ? '关闭中' : '备车中';
      else if (job.active) stateNode.textContent = '已开启';
      else if (scheduled) stateNode.textContent = '已预约';
      else stateNode.textContent = state.online ? '待开启' : '离线';
    });
    const schedNames = [];
    let schedCount = 0;
    ['summer', 'winter'].forEach((name) => {
      const count = activeTimesOf(appts[name]).length;
      if (appts[name].enabled && count > 0) { schedNames.push(TRAVEL_DEFS[name].short); schedCount += count; }
    });
    el.scheduleLabel.textContent = schedNames.length === 0 ? '未预约' : schedNames.length === 1 ? `已预约 ${schedNames[0]} ${schedCount} 个` : `已预约 ${schedNames.join('·')}`;
    el.cabinSched.classList.toggle('is-off', schedNames.length === 0);
  }

  function setQuickTone(node, tone) { setTone(node, tone); }
  function setTone(node, tone) {
    if (!node) return;
    clearClasses(node, ['tone-accent', 'tone-cool', 'tone-warm', 'tone-amber', 'tone-mint']);
    if (tone) node.classList.add('tone-' + tone);
  }

  /* ---------------- UI：车辆页 ---------------- */

  function todayStats() {
    const today = state.trips.filter((t) => t.day === 'today');
    const km = today.reduce((a, t) => a + t.km, 0);
    const energy = today.reduce((a, t) => a + t.energy, 0);
    return { km, energy, per100: km > 0 ? (energy / km) * 100 : 0, count: today.length };
  }

  function fmtUpdated(ts) {
    const d = new Date(ts);
    return `${pad(d.getMonth() + 1)}/${pad(d.getDate())} ${timeHM(d)}`;
  }

  function updateVehicle(d) {
    const b = state.battery;
    const c = state.climate;
    const t = state.telemetry;

    // 顶部元信息：车内温度 + 上次更新（参照原生「状态详情」）
    el.vCabinTemp.textContent = c.cabin;
    el.vUpdated.textContent = fmtUpdated(state.syncedAt);

    // 俯视车图四轮胎压
    const tireSet = (wrap, node, key) => {
      const v = t.tires[key];
      node.textContent = v.toFixed(1);
      wrap.classList.toggle('warn', v < 2.1 || v > 2.8);
    };
    tireSet(el.vTireFLWrap, el.vTireFL, 'fl');
    tireSet(el.vTireFRWrap, el.vTireFR, 'fr');
    tireSet(el.vTireRLWrap, el.vTireRL, 'rl');
    tireSet(el.vTireRRWrap, el.vTireRR, 'rr');
    el.vCarStage.classList.toggle('is-warn', d.warnTires.length > 0);

    // 能量条：左侧状态文字，右侧续航，下方 SOC 进度线
    const low = b.soc <= 20;
    const crit = b.soc <= 15;
    clearClasses(el.energyBar, ['is-charge', 'is-low', 'is-critical']);
    clearClasses(el.ebState, ['mint', 'amber', 'red']);
    el.vRange.textContent = b.range;
    el.ebFill.style.width = `${b.soc}%`;
    if (b.charging) {
      el.energyBar.classList.add('is-charge');
      el.ebState.classList.add('mint');
      setUse(el.ebStateIc, 'bolt');
      el.ebStateTxt.textContent = `充电中 · 约 ${b.remainMin} 分钟到 ${b.chargeLimit}%`;
    } else if (low) {
      el.energyBar.classList.add(crit ? 'is-critical' : 'is-low');
      el.ebState.classList.add(crit ? 'red' : 'amber');
      setUse(el.ebStateIc, 'alert');
      el.ebStateTxt.textContent = `${crit ? '电量过低' : '电量偏低'} · ${b.soc}%`;
    } else {
      setUse(el.ebStateIc, 'battery');
      el.ebStateTxt.textContent = `电量 ${b.soc}% · 健康 ${b.soh}%`;
    }

    // 车辆健康四项：总里程 / 动力电池 / 12V 蓄电池 / 胎压
    el.vhOdoVal.textContent = Math.round(t.odometer).toLocaleString('en-US');

    clearClasses(el.vhBattery, ['is-warn', 'is-charge']);
    if (b.charging) {
      el.vhBattery.classList.add('is-charge');
      el.vhBatteryMain.textContent = '充电中';
      el.vhBatterySub.textContent = `${b.remainMin} 分钟`;
    } else if (low) {
      el.vhBattery.classList.add('is-warn');
      el.vhBatteryMain.textContent = crit ? '电量过低' : '电量偏低';
      el.vhBatterySub.textContent = `健康 ${b.soh}%`;
    } else {
      el.vhBatteryMain.textContent = '正常';
      el.vhBatterySub.textContent = `健康 ${b.soh}%`;
    }

    const v12warn = t.voltage12v < 12.3;
    el.vh12v.classList.toggle('is-warn', v12warn);
    el.vh12vMain.textContent = v12warn ? '电量偏低' : '正常';
    el.vh12vSub.textContent = `${t.voltage12v.toFixed(1)} V`;

    const tireVals = Object.values(t.tires);
    const tmin = Math.min(...tireVals);
    const tmax = Math.max(...tireVals);
    el.vhTire.classList.toggle('is-warn', d.warnTires.length > 0);
    if (d.warnTires.length) {
      const w = d.warnTires[0];
      el.vhTireMain.textContent = `${WIN_NAMES[w.k]}${w.v < 2.1 ? '偏低' : '偏高'}`;
      el.vhTireSub.textContent = `${w.v.toFixed(1)} bar`;
    } else {
      el.vhTireMain.textContent = '正常';
      el.vhTireSub.textContent = `${tmin.toFixed(1)}–${tmax.toFixed(1)} bar`;
    }

    // 明细入口：门窗 / 空调 / 停放位置
    const extras = [];
    if (d.openWins.length) extras.push(windowSummary(d));
    if (state.trunkOpen) extras.push('后备箱已开');
    el.vDoorText.textContent = `${state.vehicle.locked ? '已锁车' : '已解锁'} · ${extras.length ? extras.join(' · ') : '全部关闭'}`;
    el.vLinkDoors.querySelector('use')?.setAttribute('href', state.vehicle.locked ? '#i-lock' : '#i-unlock');
    el.vAcText.textContent = pending.climate
      ? '下发中…'
      : `${c.power ? (d.cmode === 'cool' ? '制冷中' : '制热中') : '已关闭'} · ${c.target.toFixed(1)}°C`;
    el.vPlaceText.textContent = `${t.place.split(' · ')[0]} · ${t.parked} 层` + (state.online ? '' : ' · 离线');
  }

  function renderTripList() {
    el.tripList.innerHTML = state.trips.map((t) => `
      <button type="button" class="trip-item" data-trip="${t.id}">
        <span class="ti-main">
          <span class="ti-route">${t.from}${ICON('chevron')}${t.to}</span>
          <span class="ti-meta">${t.date} ${t.start} · ${t.min} 分钟 · ${t.per100.toFixed(1)} kWh/100km</span>
        </span>
        <span class="ti-right"><b>${t.km.toFixed(1)}</b><small>km</small>${ICON('chevron')}</span>
      </button>`).join('');
  }

  function updateTrips() {
    const t = todayStats();
    const isToday = tripPeriod === 'today';
    $$('.mini-seg [data-period]').forEach((b) => b.classList.toggle('active', b.dataset.period === tripPeriod));
    el.tripBig.textContent = isToday ? t.km.toFixed(1) : WEEK.km.toFixed(1);
    el.tripCount.textContent = isToday ? t.count : WEEK.trips;
    el.tripPer100.textContent = isToday ? t.per100.toFixed(1) : WEEK.per100.toFixed(1);
    el.tripEnergy.textContent = isToday ? t.energy.toFixed(1) : WEEK.energy.toFixed(1);
    const max = Math.max(...WEEK.bars);
    $$('#bars .bar').forEach((bar, i) => { bar.style.height = `${Math.max(7, Math.round((WEEK.bars[i] / max) * 100))}%`; });
    renderTripList();
  }

  function speedSvg(samples) {
    const w = 320, h = 78, topPad = 8, bottomPad = 8;
    const max = Math.max(...samples, 1);
    const pts = samples.map((v, i) => {
      const x = (i / (samples.length - 1)) * w;
      const y = h - bottomPad - (v / max) * (h - topPad - bottomPad);
      return `${x.toFixed(1)},${y.toFixed(1)}`;
    }).join(' ');
    return `<svg class="speed-svg" viewBox="0 0 ${w} ${h}" preserveAspectRatio="none" aria-hidden="true">
      <defs><linearGradient id="speedFill" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="var(--accent)" stop-opacity=".28"/><stop offset="100%" stop-color="var(--accent)" stop-opacity="0"/></linearGradient></defs>
      <line x1="0" y1="${h - bottomPad}" x2="${w}" y2="${h - bottomPad}" stroke="var(--hairline)" stroke-width="1" stroke-dasharray="3 5"/>
      <polygon points="0,${h - bottomPad} ${pts} ${w},${h - bottomPad}" fill="url(#speedFill)"/>
      <polyline points="${pts}" fill="none" stroke="var(--accent)" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
    </svg>`;
  }

  function openTripDetail(id) {
    const t = state.trips.find((x) => x.id === id);
    if (!t) return;
    el.tripSheetSub.textContent = `${t.date} · ${t.start} – ${t.end}`;
    const delta = t.startSoc - t.endSoc;
    el.tripDetail.innerHTML = `
      <div class="td-top">
        <div class="td-time"><span>${t.date} ${t.start} 出发 · ${t.end} 到达</span><span>${t.min} 分钟</span></div>
        <div class="td-route-row">
          <div class="td-dots"><span class="td-dot"></span><i></i><span class="td-dot end"></span></div>
          <div class="td-places"><span>${t.from}</span><span>${t.to}</span></div>
          <div class="td-distance"><b>${t.km.toFixed(1)}</b><small>km</small></div>
        </div>
      </div>
      <div class="td-grid">
        <div class="td-stat"><span>总能耗</span><b>${t.energy.toFixed(1)}<small>kWh</small></b></div>
        <div class="td-stat"><span>百公里电耗</span><b>${t.per100.toFixed(1)}<small>kWh</small></b></div>
        <div class="td-stat"><span>平均车速</span><b>${t.avg.toFixed(1)}<small>km/h</small></b></div>
        <div class="td-stat"><span>最高车速</span><b>${t.max.toFixed(0)}<small>km/h</small></b></div>
      </div>
      <div class="td-soc">
        <div class="td-soc-head"><span>起止电量</span><b>-${delta}% · 续航 -${t.rangeDelta} km</b></div>
        <div class="td-soc-vals"><b>${t.startSoc}%</b>${ICON('arrow-right')}<b style="color:var(--accent)">${t.endSoc}%</b></div>
        <div class="td-soc-bar"><i style="left:${100 - t.startSoc}%;width:${delta}%"></i></div>
      </div>
      <div class="td-chart">
        <div class="td-chart-head"><span>速度曲线</span><b>能量回收 +${t.regen.toFixed(1)} kWh</b></div>
        ${speedSvg(t.speed)}
      </div>`;
    openSheet('trip');
  }

  /* ---------------- UI：各弹层 ---------------- */

  function updateKeySheet(d) {
    const v = state.vehicle;
    el.keyHero.classList.toggle('on', d.connected);
    el.keyHero.classList.toggle('off', !d.connected);

    if (!state.online) {
      el.keySheetPill.textContent = '车辆离线'; el.keySheetPill.className = 'state-pill amber';
    } else if (!v.bleConnected) {
      el.keySheetPill.textContent = '蓝牙未连接'; el.keySheetPill.className = 'state-pill amber';
    } else if (v.passiveArmed) {
      el.keySheetPill.textContent = '无感解锁中'; el.keySheetPill.className = 'state-pill accent';
    } else {
      el.keySheetPill.textContent = '蓝牙已连接'; el.keySheetPill.className = 'state-pill';
    }

    el.switchPassive.classList.toggle('on', d.keyActive);
    el.switchPassive.classList.toggle('is-disabled', !d.connected);
    el.switchPassive.setAttribute('aria-checked', String(d.keyActive));

    el.keySensLabel.textContent = SENS_NAMES[v.keySensitivity] || '标准';
    $$('[data-sens]').forEach((b) => b.classList.toggle('active', b.dataset.sens === v.keySensitivity));
    el.keyInfoChannel.textContent = d.connected ? '蓝牙直连' : '未连接';
    el.keyInfoAuth.textContent = state.key.lastAuth || (d.connected ? '刚刚' : '2 分钟前');
    el.accKeyState.textContent = d.connected ? '已连接' : '未连接';
  }

  function updateAcPage(d) {
    const c = state.climate;
    const jobW = state.scenes.winter;
    const jobS = state.scenes.summer;

    clearClasses(el.acPage, ['is-on', 'is-cool', 'is-warm', 'is-heat', 'is-vent', 'is-pending']);
    if (c.power) el.acPage.classList.add('is-on', d.cmode === 'cool' ? 'is-cool' : 'is-warm');
    if (d.anyHeat) el.acPage.classList.add('is-heat');
    if (d.anyVent) el.acPage.classList.add('is-vent');
    el.acPage.classList.toggle('is-pending', pending.climate);

    el.acCabinTemp.textContent = c.cabin;
    el.acOutsideTemp.textContent = c.outside;
    el.acTemp.textContent = c.target.toFixed(1);
    el.acStatusText.textContent = pending.climate
      ? '正在下发 · 等待车辆回执'
      : c.power ? `${d.cmode === 'cool' ? '制冷中' : '制热中'} · 约 10 分钟后自动关闭` : '空调已关闭';

    el.acPagePill.hidden = acTab === 'travel';
    el.acPagePill.textContent = pending.climate ? '下发中' : c.power ? (d.cmode === 'cool' ? '制冷中' : '制热中') : '已关闭';
    el.acPagePill.className = 'state-pill' + (pending.climate ? '' : c.power ? (d.cmode === 'cool' ? ' cool' : ' warm') : '');

    el.acToggleBtn.classList.toggle('is-on', c.power);
    el.acToggleBtn.setAttribute('aria-pressed', String(c.power));
    setTone(el.acToggleBtn, c.power ? d.cmode : null);
    el.acToggleLabel.textContent = pending.climate ? '下发中…' : c.power ? '空调已开' : '空调已关';

    const fastCool = c.power && d.cmode === 'cool' && c.target <= 18;
    const fastHeat = c.power && d.cmode === 'heat' && c.target >= 32;
    el.acQuickCool.classList.toggle('is-active', fastCool);
    el.acQuickCool.setAttribute('aria-pressed', String(fastCool));
    el.acQuickHeat.classList.toggle('is-active', fastHeat);
    el.acQuickHeat.setAttribute('aria-pressed', String(fastHeat));

    renderTravel();

    // 示意图上的功能按钮：位置与原厂 App 一致，图标即功能
    el.acHotFront.classList.toggle('is-on', c.frontDefrost);
    el.acHotFront.setAttribute('aria-pressed', String(c.frontDefrost));
    el.acHotRear.classList.toggle('is-on', c.rearDefrost);
    el.acHotRear.setAttribute('aria-pressed', String(c.rearDefrost));
    const hotSeat = (btn, seat, kind, level) => {
      const seatName = seat === 'driver' ? '主驾' : '副驾';
      const kindName = kind === 'heat' ? '加热' : '通风';
      btn.classList.toggle('is-on', level > 0);
      btn.setAttribute('aria-pressed', String(level > 0));
      btn.querySelectorAll('.hot-bars i').forEach((bar, i) => bar.classList.toggle('on', i < level));
      btn.setAttribute('aria-label', `${seatName}座椅${kindName}${level > 0 ? ' ' + level + ' 档' : '已关闭'}，点按切换档位`);
    };
    hotSeat(el.acHotHeatDriver, 'driver', 'heat', c.driverHeat);
    hotSeat(el.acHotHeatPassenger, 'passenger', 'heat', c.passengerHeat);
    hotSeat(el.acHotVentDriver, 'driver', 'vent', c.driverVent);
    hotSeat(el.acHotVentPassenger, 'passenger', 'vent', c.passengerVent);

    // 下发期间的空调控制回执浮层
    const showProg = acPageOpen && pending.climate && !!climateTask;
    el.acProgress.classList.toggle('show', showProg);
    el.acProgress.setAttribute('aria-hidden', String(!showProg));
    if (showProg) el.acpResult.textContent = climateTask.result;
  }

  function updateWindowsSheet(d) {
    $$('.win-option').forEach((btn) => {
      const on = btn.dataset.winChoice === windowDraft;
      btn.classList.toggle('selected', on);
      btn.setAttribute('aria-pressed', String(on));
    });
  }

  function updateTireSheet(d) {
    const t = state.telemetry.tires;
    const setTag = (tag, valNode, key) => {
      const v = t[key];
      const warn = v < 2.1 || v > 2.8;
      valNode.textContent = v.toFixed(1);
      tag.classList.toggle('warn', warn);
    };
    setTag(el.tireTagFL, el.tireValFL, 'fl');
    setTag(el.tireTagFR, el.tireValFR, 'fr');
    setTag(el.tireTagRL, el.tireValRL, 'rl');
    setTag(el.tireTagRR, el.tireValRR, 'rr');
    if (!d.warnTires.length) el.tireSheetSub.textContent = '四轮正常';
    else if (d.warnTires.length === 1) el.tireSheetSub.textContent = `${WIN_NAMES[d.warnTires[0].k]}${d.warnTires[0].v < 2.1 ? '偏低' : '偏高'}`;
    else el.tireSheetSub.textContent = `${d.warnTires.length} 项需关注`;
    el.tireSheetSub.classList.toggle('warn', d.warnTires.length > 0);

    el.doorStatusLock.classList.remove('accent', 'warn');
    el.doorStatusLock.querySelector('use')?.setAttribute('href', state.vehicle.locked ? '#i-lock' : '#i-unlock');
    el.doorStatusLock.querySelector('b').textContent = state.vehicle.locked ? '已锁车' : '已解锁';
    el.doorStatusLock.classList.toggle('accent', !state.vehicle.locked);

    const open = d.openWins;
    el.doorStatusWin.classList.toggle('warn', open.length > 0);
    el.doorStatusWin.querySelector('b').textContent = windowSummary(d);

    el.doorStatusTrunk.classList.toggle('warn', state.trunkOpen);
    el.doorStatusTrunk.querySelector('b').textContent = state.trunkOpen ? '后备箱已开' : '后备箱已关';
  }

  function updateLocationSheet() {
    el.locSub.textContent = state.telemetry.place;
    el.mapChipText.textContent = state.telemetry.parked;
    const m = state.telemetry.parkedMin;
    el.locStay.textContent = `已停 ${Math.floor(m / 60)} 小时 ${m % 60} 分`;
  }

  function renderTravel() {
    const appts = state.appointments;
    [['summer', el.trCardSummer, el.trPowerSummer, el.trSummerSummary], ['winter', el.trCardWinter, el.trPowerWinter, el.trWinterSummary]].forEach(([name, card, power, summary]) => {
      const appt = appts[name];
      const count = activeTimesOf(appt).length;
      const def = TRAVEL_DEFS[name];
      card.classList.toggle('is-enabled', appt.enabled);
      card.classList.toggle('is-scheduled', appt.enabled && count > 0);
      power.classList.toggle('is-on', appt.enabled);
      power.setAttribute('aria-pressed', String(appt.enabled));
      power.setAttribute('aria-label', `${def.name}预约${appt.enabled ? '已开启，点按关闭' : '已关闭，点按开启'}`);
      summary.textContent = count > 0 ? `已预约 ${count} 个行程` : '暂无预约行程';
    });

    const scene = acDetailScene;
    el.travelListView.hidden = !!scene;
    el.travelDetailView.hidden = !scene;
    if (!scene) return;
    const def = TRAVEL_DEFS[scene];
    const appt = appts[scene];
    const count = activeTimesOf(appt).length;
    el.trDetailHero.className = 'tr-hero ' + scene;
    el.trDetailTitle.textContent = def.name;
    el.trDetailDesc.textContent = def.desc;
    setUse(el.trDetailIcon, def.icon);
    el.trDetailPowerTitle.textContent = appt.enabled ? '预约已开启' : '预约已关闭';
    el.trDetailPowerSub.textContent = count > 0 ? `已预约 ${count} 个行程` : '暂无预约行程';
    el.trDetailSwitch.dataset.scene = scene;
    el.trDetailSwitch.classList.toggle('is-on', appt.enabled);
    el.trDetailSwitch.setAttribute('aria-checked', String(appt.enabled));
    el.trDetailSwitch.setAttribute('aria-label', `${def.name}预约${appt.enabled ? '已开启，点按关闭' : '已关闭，点按开启'}`);

    el.trItems.innerHTML = def.items.map((it) => {
      const on = !!appt.items[it.key];
      return `<button type="button" class="tr-item${on ? ' is-on' : ''}" data-action="toggle-travel-item" data-scene="${scene}" data-item="${it.key}" aria-pressed="${on}">
        <span class="tr-check" aria-hidden="true"></span>
        <span class="tr-item-name">${it.name}</span>
        ${it.value ? `<span class="tr-item-val">${it.value}</span>` : ''}
      </button>`;
    }).join('');

    el.trTimes.innerHTML = appt.times.length ? appt.times.map((t, i) => `<div class="tr-time${t.active ? ' is-on' : ''}">
        <button type="button" class="tr-time-check" data-action="toggle-travel-time" data-scene="${scene}" data-index="${i}" aria-pressed="${t.active}" aria-label="${t.active ? '停用' : '启用'} ${t.time} 预约"><span class="tr-check" aria-hidden="true"></span></button>
        <button type="button" class="tr-time-main" data-action="edit-travel-time" data-scene="${scene}" data-index="${i}" aria-label="编辑 ${t.time} 预约时间"><b>${t.time}</b><small>${fmtDays(t.days)}</small></button>
      </div>`).join('') : '<div class="tr-empty">还没有预约时间，点下方按钮添加。</div>';

    const full = appt.times.length >= 3;
    el.trAddTime.disabled = full;
    el.trAddTime.classList.toggle('is-full', full);
    el.trAddTimeText.textContent = full ? '已添加 3 个时间' : '添加预约时间';
    const running = state.scenes[scene].running;
    el.trRunNow.disabled = running;
    el.trRunNow.innerHTML = running ? '<span class="spinner"></span>正在备车…' : `${ICON('bolt')}立即执行一次`;
  }

  function renderExecLog() {
    if (!el.execLogList) return;
    const list = state.execLog || [];
    if (!list.length) { el.execLogList.innerHTML = '<div class="exec-empty">还没有执行记录</div>'; return; }
    el.execLogList.innerHTML = list.slice(0, 12).map((it) => `<div class="exec-item">
        <span class="exec-ic ${it.scene}">${ICON(TRAVEL_DEFS[it.scene].icon)}</span>
        <span class="exec-txt"><b>${TRAVEL_DEFS[it.scene].name}</b><small>${it.date} ${it.time} · ${it.kind}</small></span>
        <span class="exec-state">${it.status}</span>
      </div>`).join('');
  }

  const WHEEL_ITEM_H = 40;
  const WHEEL_HOURS = 24;
  const WHEEL_MINS = 60;

  function renderTimeWheels() {
    if (!el.hourWheel || !el.minWheel) return;
    if (!el.hourWheel.children.length) {
      el.hourWheel.innerHTML = Array.from({ length: WHEEL_HOURS }, (_, i) => `<button type="button" class="tw-item" data-wheel-hour="${i}" role="option">${pad(i)}</button>`).join('');
    }
    if (!el.minWheel.children.length) {
      el.minWheel.innerHTML = Array.from({ length: WHEEL_MINS }, (_, i) => `<button type="button" class="tw-item" data-wheel-min="${i}" role="option">${pad(i)}</button>`).join('');
    }
  }

  function highlightTimeWheel() {
    if (!timeDraft || !el.hourWheel || !el.minWheel) return;
    const parts = timeDraft.time.split(':');
    const hh = clamp(Number(parts[0]) || 0, 0, 23);
    const mi = clamp(Number(parts[1]) || 0, 0, WHEEL_MINS - 1);
    Array.from(el.hourWheel.children).forEach((b, i) => {
      const on = i === hh;
      b.classList.toggle('selected', on);
      b.setAttribute('aria-selected', String(on));
    });
    Array.from(el.minWheel.children).forEach((b, i) => {
      const on = i === mi;
      b.classList.toggle('selected', on);
      b.setAttribute('aria-selected', String(on));
    });
    el.timePreview.textContent = `${pad(hh)}:${pad(mi)}`;
    el.timePreview.dataset.h = String(hh);
    el.timePreview.dataset.m = String(mi);
  }

  function syncTimeFromWheels() {
    if (!timeDraft) return;
    const hh = clamp(Math.round(el.hourWheel.scrollTop / WHEEL_ITEM_H), 0, WHEEL_HOURS - 1);
    const mi = clamp(Math.round(el.minWheel.scrollTop / WHEEL_ITEM_H), 0, WHEEL_MINS - 1);
    timeDraft.time = `${pad(hh)}:${pad(mi)}`;
    highlightTimeWheel();
  }

  function updateTimeSheet() {
    if (!timeDraft) return;
    const def = TRAVEL_DEFS[timeDraft.scene];
    el.timeSheetTitle.textContent = timeDraft.index < 0 ? '添加预约时间' : '编辑预约时间';
    el.timeSheetSub.textContent = `${def.name} · 最多设置 3 个时间`;
    renderTimeWheels();
    const parts = timeDraft.time.split(':');
    const hh = clamp(Number(parts[0]) || 0, 0, 23);
    const mi = clamp(Number(parts[1]) || 0, 0, WHEEL_MINS - 1);
    el.hourWheel.scrollTop = hh * WHEEL_ITEM_H;
    el.minWheel.scrollTop = mi * WHEEL_ITEM_H;
    highlightTimeWheel();
    $$('[data-day-opt]').forEach((b) => b.classList.toggle('active', timeDraft.days.includes(Number(b.dataset.dayOpt))));
    el.timeDeleteBtn.hidden = timeDraft.index < 0;
    el.timeActions.classList.toggle('single', timeDraft.index < 0);
  }

  function openTimeEditor(scene, index) {
    const appt = state.appointments[scene];
    if (index < 0 && appt.times.length >= 3) { showToast('最多设置 3 个时间', 'warn'); return; }
    const existing = index >= 0 ? appt.times[index] : null;
    timeDraft = { scene, index, time: existing ? existing.time : '07:30', days: existing ? existing.days.slice() : [1, 2, 3, 4, 5] };
    openSheet('time');
  }

  function saveTimeDraft() {
    if (!timeDraft) return;
    if (!timeDraft.days.length) { showToast('请选择重复日期', 'warn'); return; }
    const appt = state.appointments[timeDraft.scene];
    if (timeDraft.index < 0) {
      if (appt.times.length >= 3) { showToast('最多设置 3 个时间', 'warn'); return; }
      appt.times.push({ time: timeDraft.time, days: timeDraft.days.slice().sort((a, b) => a - b), active: true });
    } else {
      const t = appt.times[timeDraft.index];
      t.time = timeDraft.time;
      t.days = timeDraft.days.slice().sort((a, b) => a - b);
    }
    timeDraft = null;
    closeSheet();
    updateUI();
    showToast('预约时间已保存', 'ok');
  }

  function deleteTimeDraft() {
    if (!timeDraft || timeDraft.index < 0) return;
    const appt = state.appointments[timeDraft.scene];
    appt.times.splice(timeDraft.index, 1);
    timeDraft = null;
    closeSheet();
    updateUI();
    showToast('预约时间已删除', 'info');
  }

  function requestToggleTravelScene(scene) {
    const appt = state.appointments[scene];
    const def = TRAVEL_DEFS[scene];
    if (appt.enabled) {
      if (state.prefs.confirmSceneOff === false) {
        appt.enabled = false;
        updateUI();
        showToast(`${def.name}预约已关闭`, 'info');
        return;
      }
      openModal({
        icon: 'power', title: `确定${def.name}关闭？`,
        body: '关闭后车辆不会再按预约时间自动备车，已设置的时间会保留。<label class="modal-check"><input type="checkbox" id="noRemindScene"><span>不再提醒</span></label>',
        actions: [
          { label: '取消', kind: 'ghost', onClick: closeModal },
          { label: '确定', kind: 'primary', onClick: () => {
            const cb = document.getElementById('noRemindScene');
            if (cb && cb.checked) state.prefs.confirmSceneOff = false;
            closeModal();
            state.appointments[scene].enabled = false;
            updateUI();
            showToast(`${def.name}预约已关闭`, 'info');
          } }
        ]
      });
    } else {
      appt.enabled = true;
      if (activeTimesOf(appt).length === 0 && appt.times.length) appt.times.forEach((t) => { t.active = true; });
      updateUI();
      showToast(`${def.name}预约已开启`, 'ok');
    }
  }

  function getAccountAvatar() {
    const av = state.account.avatar;
    if (av && av.type === 'upload' && av.dataUrl) return av;
    return { type: 'preset', id: av && AVATAR_MAP[av.id] ? av.id : 'av1' };
  }

  function avatarHtml(avatar) {
    if (avatar.type === 'upload' && avatar.dataUrl) return `<img src="${avatar.dataUrl}" alt="" draggable="false" />`;
    const def = AVATAR_MAP[avatar.id] || AVATARS[0];
    return `<span class="av-glyph ${def.cls}"><svg class="ic" aria-hidden="true"><use href="#i-${def.icon}"></use></svg></span>`;
  }

  function renderAvatarPicker() {
    if (!el.avatarGrid) return;
    const cur = getAccountAvatar();
    el.avatarPicker.hidden = !avatarPickerOpen;
    el.avatarGrid.innerHTML = AVATARS.map((a) => {
      const on = cur.type === 'preset' && cur.id === a.id;
      return `<button type="button" class="avatar-opt${on ? ' selected' : ''}" data-avatar-preset="${a.id}" aria-pressed="${on}" aria-label="${a.name}头像"><span class="avatar-view">${avatarHtml({ type: 'preset', id: a.id })}</span></button>`;
    }).join('');
    const uploadOn = cur.type === 'upload';
    el.avatarUploadBtn.classList.toggle('has-photo', uploadOn);
    el.avatarUploadBtn.setAttribute('aria-pressed', String(uploadOn));
  }

  function updateAccount(d) {
    const logged = state.account.loggedIn;
    el.accountSheet.classList.toggle('logged-in', logged);
    el.accountSheet.classList.toggle('logged-out', !logged);
    const av = getAccountAvatar();
    el.avatarBtn.classList.toggle('is-logged', logged);
    el.avatarBtn.classList.toggle('is-guest', !logged);
    el.topAvatar.innerHTML = logged ? avatarHtml(av) : ICON('user');
    el.avatarBtn.setAttribute('aria-label', logged ? `我的账户与设置（已登录：${state.account.name}）` : '我的账户与设置（未登录）');
    el.accAvatarView.innerHTML = avatarHtml(av);
    renderAvatarPicker();
    const phone = state.account.phone || '13800008826';
    el.accPhone.textContent = phone.length === 11 ? `${phone.slice(0, 3)}****${phone.slice(7)}` : phone;
    el.switchNotify.classList.toggle('on', state.prefs.notifications);
    el.switchNotify.setAttribute('aria-checked', String(state.prefs.notifications));
    el.switchHaptics.classList.toggle('on', state.prefs.haptics);
    el.switchHaptics.setAttribute('aria-checked', String(state.prefs.haptics));
    el.accKeyState.textContent = d.connected ? '已连接' : '未连接';
  }

  /* ---------------- UI：主刷新 ---------------- */

  function updateUI() {
    if (!state) return;
    const d = derive();
    el.phone.classList.toggle('is-offline', !state.online);
    el.phone.classList.toggle('is-seeking', runtime.seeking);
    el.phone.dataset.ambient = d.ambient;
    el.onlineDot.classList.toggle('off', !state.online);
    el.onlineDotV.classList.toggle('off', !state.online);
    el.alertBtn.hidden = d.warnings.length === 0;

    updateSyncLabels();
    updateHome(d);
    updateHeroLog();
    renderOpLog();
    updateVehicle(d);
    updateTrips();
    updateKeySheet(d);
    updateAcPage(d);
    updateWindowsSheet(d);
    updateTireSheet(d);
    updateLocationSheet();
    renderExecLog();
    updateTimeSheet();
    updateAccount(d);
    syncScrollState();
  }

  /* ---------------- 事件处理 ---------------- */

  function handleAction(action, node) {
    switch (action) {
      case 'sync': manualSync(); break;
      case 'wake': wakeUp(); break;
      case 'open-alerts': openWarningsModal(); break;
      case 'quick-lock':
        if (Date.now() < suppressClickUntil) return;
        if (pending.lock) return;
        if (!ensureOnline()) return;
        if (state.vehicle.locked) showToast('长按解锁', 'info');
        else triggerLock();
        break;
      case 'quick-trunk': openTrunkDialog(); break;
      case 'quick-seek': toggleSeek(); break;
      case 'temp-down': tempStep(-0.5); break;
      case 'temp-up': tempStep(0.5); break;
      case 'toggle-ac': toggleAC(); break;
      case 'ac-quick-cool': quickClimate('cool'); break;
      case 'ac-quick-heat': quickClimate('heat'); break;
      case 'toggle-defrost': toggleDefrost(); break;
      case 'toggle-front-defrost': toggleFrontDefrost(); break;
      case 'cycle-seat-level': cycleSeatLevel(node.dataset.seat, node.dataset.kind); break;
      case 'set-level': setLevel(node.dataset.seat, node.dataset.kind, Number(node.dataset.level)); break;
      case 'scene-winter': runScene('winter'); break;
      case 'scene-summer': runScene('summer'); break;
      case 'win-confirm': {
        const choice = windowDraft;
        closeSheet();
        applyWindowChoice(choice);
        break;
      }
      case 'edit-avatar':
        if (!state.account.loggedIn) return;
        avatarPickerOpen = !avatarPickerOpen;
        renderAvatarPicker();
        if (avatarPickerOpen) {
          const scroller = $('.account-scroll');
          if (scroller) requestAnimationFrame(() => { scroller.scrollTop = 0; });
        }
        break;
      case 'upload-avatar': {
        if (!state.account.loggedIn) return;
        if (el.avatarFile) { el.avatarFile.value = ''; el.avatarFile.click(); }
        break;
      }
      case 'toggle-passive': {
        const d = derive();
        if (!d.connected) { showToast('蓝牙未连接', 'warn'); return; }
        const next = !state.vehicle.passiveArmed;
        state.vehicle.passiveArmed = next;
        logStart('passive', `无感解锁${next ? '开启' : '关闭'}`, '本机', 'ok');
        updateUI();
        showToast(next ? '无感解锁已开启' : '无感解锁已关闭', 'ok');
        break;
      }
      case 'toggle-travel-scene': requestToggleTravelScene(node.dataset.scene); break;
      case 'toggle-travel-item': {
        const appt = state.appointments[node.dataset.scene];
        if (appt) { appt.items[node.dataset.item] = !appt.items[node.dataset.item]; updateUI(); }
        break;
      }
      case 'toggle-travel-time': {
        const t = state.appointments[node.dataset.scene]?.times[Number(node.dataset.index)];
        if (t) { t.active = !t.active; updateUI(); }
        break;
      }
      case 'edit-travel-time': openTimeEditor(node.dataset.scene, Number(node.dataset.index)); break;
      case 'save-time': saveTimeDraft(); break;
      case 'delete-time': deleteTimeDraft(); break;
      case 'cycle-appearance': cycleAppearanceFromApp(); break;
      case 'toggle-notify': {
        state.prefs.notifications = !state.prefs.notifications;
        logStart('pref-notify', `状态通知${state.prefs.notifications ? '开启' : '关闭'}`, '本机', 'ok');
        updateUI();
        showToast(state.prefs.notifications ? '通知已开启' : '通知已关闭', 'info');
        break;
      }
      case 'toggle-haptics': {
        state.prefs.haptics = !state.prefs.haptics;
        updateUI();
        if (state.prefs.haptics) haptic();
        showToast(state.prefs.haptics ? '触感已开启' : '触感已关闭', 'info');
        break;
      }
      case 'logout': openLogoutDialog(); break;
      case 'send-code': sendCode(); break;
      case 'loc-seek':
        closeSheet();
        setTimeout(() => { if (!runtime.seeking) toggleSeek(); }, 180);
        break;
      default: break;
    }
  }

  function bindEvents() {
    el.phone.addEventListener('click', (e) => {
      const heroLog = e.target.closest('#heroLog');
      if (heroLog) {
        e.preventDefault(); e.stopPropagation();
        if (heroLog.dataset.mode === 'log') openSheet('opLog');
        else openPage('ac', 'travel');
        return;
      }
      const lastTripBtn = e.target.closest('#lastTrip');
      if (lastTripBtn) {
        e.preventDefault(); e.stopPropagation();
        if (state.trips && state.trips[0]) openTripDetail(state.trips[0].id);
        return;
      }
      const avatarPreset = e.target.closest('[data-avatar-preset]');
      if (avatarPreset) {
        state.account.avatar = { type: 'preset', id: avatarPreset.dataset.avatarPreset };
        avatarPickerOpen = false;
        updateUI();
        showToast('头像已更新', 'ok');
        return;
      }

      const sheetOpen = e.target.closest('[data-sheet-open]');
      if (sheetOpen && el.phone.contains(sheetOpen)) {
        e.preventDefault(); e.stopPropagation();
        openSheet(sheetOpen.dataset.sheetOpen);
        return;
      }
      const sheetClose = e.target.closest('[data-sheet-close]');
      if (sheetClose) { e.preventDefault(); closeSheet(); return; }

      const pageOpen = e.target.closest('[data-page-open]');
      if (pageOpen) { e.preventDefault(); openPage(pageOpen.dataset.pageOpen, pageOpen.dataset.acTabJump || 'climate'); return; }

      const pageClose = e.target.closest('[data-page-close]');
      if (pageClose) { e.preventDefault(); closePage(pageClose.dataset.pageClose); return; }

      const tabBtn = e.target.closest('[data-tab]');
      if (tabBtn) { setTab(tabBtn.dataset.tab); return; }

      const jump = e.target.closest('[data-jump]');
      if (jump) {
        setTab(jump.dataset.jump);
        if (jump.dataset.vsegTarget) setVehicleSeg(jump.dataset.vsegTarget);
        return;
      }

      const vsegJump = e.target.closest('[data-vseg-jump]');
      if (vsegJump) { setVehicleSeg(vsegJump.dataset.vsegJump); return; }

      const vsegBtn = e.target.closest('[data-vseg]');
      if (vsegBtn) { setVehicleSeg(vsegBtn.dataset.vseg); return; }

      const acTabBtn = e.target.closest('[data-ac-tab]');
      if (acTabBtn) { setAcTab(acTabBtn.dataset.acTab); return; }

      const periodBtn = e.target.closest('[data-period]');
      if (periodBtn) { tripPeriod = periodBtn.dataset.period; updateTrips(); return; }

      const tripItem = e.target.closest('[data-trip]');
      if (tripItem) { openTripDetail(tripItem.dataset.trip); return; }

      const sensBtn = e.target.closest('[data-sens]');
      if (sensBtn) {
        state.vehicle.keySensitivity = sensBtn.dataset.sens;
        logStart('key-sens', `解锁灵敏度 · ${SENS_NAMES[sensBtn.dataset.sens]}`, '本机', 'ok');
        updateUI();
        showToast(`解锁灵敏度：${SENS_NAMES[sensBtn.dataset.sens]}`, 'info');
        return;
      }

      const travelOpen = e.target.closest('[data-travel-open]');
      if (travelOpen) {
        acDetailScene = travelOpen.dataset.travelOpen;
        if (el.acScroll) el.acScroll.scrollTop = 0;
        updateUI();
        return;
      }
      if (e.target.closest('#trDetailBack')) {
        acDetailScene = null;
        if (el.acScroll) el.acScroll.scrollTop = 0;
        updateUI();
        return;
      }
      if (e.target.closest('#trRunNow')) {
        if (acDetailScene && state) { runScene(acDetailScene); updateUI(); }
        return;
      }
      if (e.target.closest('#trAddTime')) {
        if (acDetailScene && state) openTimeEditor(acDetailScene, -1);
        return;
      }

      const hourOpt = e.target.closest('[data-wheel-hour]');
      if (hourOpt && timeDraft) {
        const hh = Number(hourOpt.dataset.wheelHour);
        const mm = timeDraft.time.split(':')[1] || '00';
        timeDraft.time = `${pad(hh)}:${mm}`;
        el.hourWheel.scrollTo({ top: hh * WHEEL_ITEM_H, behavior: 'smooth' });
        highlightTimeWheel();
        return;
      }
      const minOpt = e.target.closest('[data-wheel-min]');
      if (minOpt && timeDraft) {
        const mm = Number(minOpt.dataset.wheelMin);
        const hh = timeDraft.time.split(':')[0] || '00';
        timeDraft.time = `${hh}:${pad(mm)}`;
        el.minWheel.scrollTo({ top: mm * WHEEL_ITEM_H, behavior: 'smooth' });
        highlightTimeWheel();
        return;
      }
      const dayOpt = e.target.closest('[data-day-opt]');
      if (dayOpt && timeDraft) {
        const d = Number(dayOpt.dataset.dayOpt);
        timeDraft.days = timeDraft.days.includes(d) ? timeDraft.days.filter((x) => x !== d) : timeDraft.days.concat(d);
        updateTimeSheet();
        return;
      }
      const dayPreset = e.target.closest('[data-day-preset]');
      if (dayPreset && timeDraft) {
        const p = dayPreset.dataset.dayPreset;
        timeDraft.days = p === 'work' ? [1, 2, 3, 4, 5] : p === 'weekend' ? [6, 7] : [1, 2, 3, 4, 5, 6, 7];
        updateTimeSheet();
        return;
      }

      const goto = e.target.closest('[data-goto]');
      if (goto) {
        const target = goto.dataset.goto;
        if (activeSheet) closeSheet();
        if (acPageOpen) closePage('ac');
        if (target === 'vehicle') {
          setTab('vehicle');
          if (goto.dataset.vsegTarget) setVehicleSeg(goto.dataset.vsegTarget);
        } else setTab(target);
        return;
      }

      const winChoice = e.target.closest('[data-win-choice]');
      if (winChoice) {
        windowDraft = winChoice.dataset.winChoice;
        updateUI();
        return;
      }

      const actionNode = e.target.closest('[data-action]');
      if (actionNode) handleAction(actionNode.dataset.action, actionNode);
    });

    // 长按解锁：只在已锁车、在线、没有弹层/弹窗时触发
    bindHold(el.tileLock, 640,
      () => state.vehicle.locked && !pending.lock && state.online && activeSheet === null && modalCfg === null,
      () => { suppressClickUntil = Date.now() + 520; triggerUnlock(); });

    // 弹窗遮罩与 ESC
    el.modalLayer.addEventListener('click', (e) => {
      if (e.target.classList.contains('modal-backdrop')) closeModal();
    });
    el.sheetBackdrop.addEventListener('click', closeSheet);

    $$('[data-theme-set]').forEach((btn) => btn.addEventListener('click', () => applyTheme(btn.dataset.themeSet)));
    $$('[data-preset]').forEach((btn) => btn.addEventListener('click', () => applyPreset(btn.dataset.preset)));

    el.loginForm.addEventListener('submit', submitLogin);
    el.loginPhone.addEventListener('input', () => { el.loginHint.classList.remove('err'); });
    el.loginCode.addEventListener('input', () => { el.loginHint.classList.remove('err'); });
    [el.hourWheel, el.minWheel].forEach((wheel) => {
      if (!wheel) return;
      wheel.addEventListener('scroll', () => {
        if (!timeDraft) return;
        clearTimeout(timeWheelTimer);
        timeWheelTimer = setTimeout(syncTimeFromWheels, 90);
      }, { passive: true });
    });
    if (el.avatarFile) {
      el.avatarFile.addEventListener('change', () => {
        const file = el.avatarFile.files && el.avatarFile.files[0];
        if (!file) return;
        if (!file.type || !file.type.startsWith('image/')) { showToast('请选择图片文件', 'warn'); return; }
        if (file.size > 6 * 1024 * 1024) { showToast('图片请控制在 6MB 以内', 'warn'); return; }
        const reader = new FileReader();
        reader.onload = () => {
          state.account.avatar = { type: 'upload', dataUrl: String(reader.result) };
          avatarPickerOpen = false;
          updateUI();
          showToast('头像已更新', 'ok');
        };
        reader.onerror = () => showToast('图片读取失败', 'err');
        reader.readAsDataURL(file);
      });
    }

    window.addEventListener('keydown', (e) => {
      if (e.key !== 'Escape') return;
      if (modalCfg) { closeModal(); return; }
      if (activeSheet) { closeSheet(); return; }
      if (acPageOpen) closePage('ac');
    });

    $$('.screen').forEach((s) => {
      s.addEventListener('scroll', () => {
        if (s.classList.contains('active')) el.phone.classList.toggle('is-scrolled', s.scrollTop > 6);
      }, { passive: true });
    });

    window.addEventListener('resize', fitPhone);
  }

  /* ---------------- 自适应缩放（桌面端） ---------------- */

  function fitPhone() {
    const w = window.innerWidth;
    const root = document.documentElement;
    if (w <= 760) { root.style.removeProperty('--pscale'); return; }
    const shell = $('.phone-shell');
    const top = shell.getBoundingClientRect().top;
    const avail = window.innerHeight - top - 54;
    const scale = clamp(avail / 852, 0.72, 1);
    root.style.setProperty('--pscale', scale.toFixed(3));
  }

  /* ---------------- 初始化 ---------------- */

  function init() {
    cacheEls();
    cacheSheets();
    bindEvents();
    updateClock();
    applyPreset('locked', { silent: true });
    tick();
    setInterval(tick, 1000);
    setInterval(updateClock, 10000);
    fitPhone();
    setTimeout(fitPhone, 350);
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})();
