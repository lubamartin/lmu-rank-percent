#Requires -Version 5.1
<#
.SYNOPSIS
  Shared core for LMU Mods. Dot-sourced by install.ps1, install-gui.ps1, uninstall.ps1.

.DESCRIPTION
  Mods:
  - "rank"        : Rank Percent - restores DR/SR percentages (RankSquare, RankCard, ReasonBox, RankBreakdown).
  - "raceweekend" : Race Weekend Conditions - button on the online event screen that copies
                    event conditions into a new singleplayer Race Weekend.
#>
$ErrorActionPreference = "Stop"

$script:LMUPluginRoot = $PSScriptRoot
$script:RankMarker = "/*LMU-RANK-PERCENT*/"
$script:RwcMarker = "/*LMU-RW-CONDITIONS*/"

function Write-ModLog {
  param([string]$Message)
  if ($global:LMUModLogSink) { & $global:LMUModLogSink $Message } else { Write-Host $Message }
}

function Find-LmuRoot {
  param([string]$Hint)
  if ($Hint -and (Test-Path (Join-Path $Hint "Bin\UI.zip"))) {
    return (Resolve-Path $Hint).Path
  }

  $candidates = @(
    "E:\SteamLibrary\steamapps\common\Le Mans Ultimate",
    "C:\Program Files (x86)\Steam\steamapps\common\Le Mans Ultimate",
    "D:\SteamLibrary\steamapps\common\Le Mans Ultimate",
    "F:\SteamLibrary\steamapps\common\Le Mans Ultimate"
  )
  foreach ($c in $candidates) {
    if (Test-Path (Join-Path $c "Bin\UI.zip")) { return $c }
  }

  $steamPath = (Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
  if ($steamPath) {
    $vdf = Join-Path $steamPath "steamapps\libraryfolders.vdf"
    if (Test-Path $vdf) {
      $libs = @($steamPath)
      $libs += (Get-Content $vdf -Raw | Select-String -Pattern '"path"\s+"([^"]+)"' -AllMatches).Matches |
        ForEach-Object { $_.Groups[1].Value -replace "\\\\", "\" }
      foreach ($lib in ($libs | Select-Object -Unique)) {
        $p = Join-Path $lib "steamapps\common\Le Mans Ultimate"
        if (Test-Path (Join-Path $p "Bin\UI.zip")) { return $p }
      }
    }
  }
  throw "Could not find Le Mans Ultimate (Bin\UI.zip). Pass -GameRoot 'X:\path\to\Le Mans Ultimate'."
}

function Update-ZipEntry {
  param(
    [string]$ZipPath,
    [string]$EntryName,
    [byte[]]$Bytes
  )
  Add-Type -AssemblyName System.IO.Compression
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = [System.IO.Compression.ZipFile]::Open($ZipPath, [System.IO.Compression.ZipArchiveMode]::Update)
  try {
    $entry = $zip.GetEntry($EntryName)
    if (-not $entry) { throw "Zip entry missing: $EntryName" }
    $entry.Delete()
    $newEntry = $zip.CreateEntry($EntryName, [System.IO.Compression.CompressionLevel]::Optimal)
    $stream = $newEntry.Open()
    try {
      $stream.Write($Bytes, 0, $Bytes.Length)
    } finally {
      $stream.Dispose()
    }
  } finally {
    $zip.Dispose()
  }
}

# =====================================================================
# Rank Percent patch blocks
# =====================================================================

$script:NewRankSquare = @'
function RankSquare({
  title: title2,
  rank: rank2,
  size = "normal",
  classNames,
  change: change2,
  allowSnapshotDelta
}) {/*LMU-RANK-PERCENT*/
  function getProgressBarWidth() {
    return size === "small" ? "4.5rem" : "8rem";
  }
  function snapshotKey() {
    return "lmu-rp:" + String(title2 || "rank") + ":" + String(rank2.rank) + ":" + String(rank2.tier);
  }
  function readPrev() {
    try {
      const raw = localStorage.getItem(snapshotKey());
      return raw ? JSON.parse(raw) : null;
    } catch (e2) {
      return null;
    }
  }
  function writePrev() {
    try {
      localStorage.setItem(snapshotKey(), JSON.stringify({
        progress: Number(rank2.progress) || 0,
        rank: rank2.rank,
        tier: rank2.tier
      }));
    } catch (e2) {
    }
  }
  function resolveChange() {
    if (change2 != null && Number.isFinite(Number(change2)) && Number(change2) !== 0) {
      return Number(change2);
    }
    if (!allowSnapshotDelta) {
      return void 0;
    }
    const prev = readPrev();
    if (prev && prev.rank === rank2.rank && Number(prev.tier) === Number(rank2.tier)) {
      const delta = (Number(rank2.progress) || 0) - (Number(prev.progress) || 0);
      if (Math.abs(delta) >= 0.05) {
        return delta;
      }
    }
    return change2 != null && Number.isFinite(Number(change2)) ? Number(change2) : void 0;
  }
  function formatChange(value2) {
    if (value2 == null || !Number.isFinite(Number(value2)) || value2 === 0) {
      return null;
    }
    const rounded = Math.round(value2 * 10) / 10;
    const sign = rounded > 0 ? "+" : "";
    return sign + rounded.toFixed(1) + "%";
  }
  const resolvedChange = resolveChange();
  const changeLabel = formatChange(resolvedChange);
  const percentLabel = Math.round(Number(rank2.progress) || 0) + "%";
  writePrev();
  return /* @__PURE__ */ jsxRuntimeExports.jsxs(
    "div",
    {
      className: getClassName(classes$21.rankSquare, {
        [classes$21.sizeSmall]: size === "small",
        [classes$21.sizeNormal]: size === "normal"
      }),
      style: {
        "--rank-color": `var(--clr-badge-${rank2.rank.toLowerCase()})`,
        "--progress-fill": `${rank2.progress}%`
      },
      children: [
        title2 && /* @__PURE__ */ jsxRuntimeExports.jsx("h4", { className: classes$21.title, children: title2 }),
        /* @__PURE__ */ jsxRuntimeExports.jsxs("div", { className: getClassName(classes$21.square, classNames == null ? void 0 : classNames.square), children: [
          /* @__PURE__ */ jsxRuntimeExports.jsxs("div", { className: classes$21.top, style: { justifyContent: "flex-start" }, children: [
            /* @__PURE__ */ jsxRuntimeExports.jsx("h4", { className: classes$21.tier, children: rank2.tier }),
            /* @__PURE__ */ jsxRuntimeExports.jsx(
              SegmentedProgressBar,
              {
                className: classes$21.progress,
                progress: {
                  value: rank2.progress / 10,
                  isRounded: true
                },
                width: getProgressBarWidth(),
                height: "0.45rem"
              }
            ),
            /* @__PURE__ */ jsxRuntimeExports.jsxs("span", {
              style: {
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                columnGap: "0.3rem",
                fontSize: size === "small" ? "0.68rem" : "0.85rem",
                fontWeight: 700,
                lineHeight: 1,
                marginTop: size === "small" ? "-0.35rem" : "-0.65rem",
                marginBottom: size === "small" ? "0.45rem" : "0.55rem",
                letterSpacing: "0.02em"
              },
              children: [
                percentLabel,
                changeLabel && /* @__PURE__ */ jsxRuntimeExports.jsx("span", {
                  style: {
                    color: resolvedChange > 0 ? "#1eff6b" : "#ff1e44",
                    fontWeight: 700
                  },
                  children: changeLabel
                })
              ]
            })
          ] }),
          /* @__PURE__ */ jsxRuntimeExports.jsx("h4", { className: getClassName("heading-4", classes$21.rank), children: rank2.rank })
        ] })
      ]
    }
  );
}
'@

$script:NewRankCard = @'
function RankCard({
  currentDriver,
  results: results2,
  nkId,
  type: type2,
  size = "normal",
  className,
  reasons
}) {/*LMU-RANK-PERCENT*/
  const { t: t2 } = useTranslation();
  const heading5 = type2 === "dr" ? t2("Driver Rank") : t2("Safety Rank");
  function getRank() {
    if (results2.teamEvent) {
      const team = results2.teams.find(
        (t22) => t22.teamMembers.some((m2) => m2.driverId === nkId)
      );
      if (type2 === "dr") {
        return team.teamRank;
      } else {
        return team.safetyRank;
      }
    } else {
      if (type2 === "dr") {
        return currentDriver == null ? void 0 : currentDriver.driverRank;
      } else {
        return currentDriver == null ? void 0 : currentDriver.safetyRank;
      }
    }
  }
  function defaultPctPerArrow(rankName) {
    switch (String(rankName || "").toLowerCase()) {
      case "bronze":
        return 15;
      case "silver":
        return 8;
      case "gold":
        return 14 / 3;
      case "platinum":
        return 7 / 3;
      default:
        return 8;
    }
  }
  function learnStoreKey() {
    return "lmu-rp-learn-v1";
  }
  function readLearnStore() {
    try {
      const raw = localStorage.getItem(learnStoreKey());
      return raw ? JSON.parse(raw) : {};
    } catch (e2) {
      return {};
    }
  }
  function writeLearnStore(store) {
    try {
      localStorage.setItem(learnStoreKey(), JSON.stringify(store));
    } catch (e2) {
    }
  }
  function tierKey(rankName) {
    return String(rankName || "").toLowerCase() || "unknown";
  }
  function learnedPctPerArrow(rankName) {
    const store = readLearnStore();
    const bucket = store[type2] && store[type2][tierKey(rankName)];
    if (bucket && bucket.n >= 1 && Number.isFinite(Number(bucket.rate)) && Number(bucket.rate) > 0) {
      return Number(bucket.rate);
    }
    return defaultPctPerArrow(rankName);
  }
  function learnFromRace(rankObj, adjustment, change) {
    const adj = Number(adjustment);
    const ch = Number(change);
    const name = rankObj && rankObj.rank;
    if (!name || !Number.isFinite(adj) || adj === 0 || !Number.isFinite(ch) || ch === 0) {
      return;
    }
    if (Math.sign(adj) !== Math.sign(ch)) {
      return;
    }
    const observed = Math.abs(ch / adj);
    if (observed < 0.5 || observed > 50) {
      return;
    }
    const store = readLearnStore();
    if (!store[type2]) {
      store[type2] = {};
    }
    const key = tierKey(name);
    const prev = store[type2][key] || { n: 0, rate: defaultPctPerArrow(name) };
    const n = Number(prev.n) || 0;
    const prevRate = Number(prev.rate);
    const base = Number.isFinite(prevRate) && prevRate > 0 ? prevRate : defaultPctPerArrow(name);
    const nextN = n + 1;
    const nextRate = (base * n + observed) / nextN;
    store[type2][key] = { n: nextN, rate: Math.round(nextRate * 1000) / 1000 };
    writeLearnStore(store);
  }
  function estimateFromAdjustment(rankObj, adjustment) {
    if (!adjustment || !Number.isFinite(Number(adjustment)) || Number(adjustment) === 0) {
      return void 0;
    }
    const pct2 = Number(adjustment) * learnedPctPerArrow(rankObj && rankObj.rank);
    return Math.round(pct2 * 10) / 10;
  }
  function getChange() {
    let value2;
    let adjustment;
    if (results2.teamEvent) {
      const team = results2.teams.find(
        (t22) => t22.teamMembers.some((m2) => m2.driverId === nkId)
      );
      if (!team) {
        value2 = void 0;
        adjustment = void 0;
      } else if (type2 === "dr") {
        value2 = team.drChange != null ? team.drChange : team.teamRankChange;
        adjustment = team.teamRankAdjustment != null ? team.teamRankAdjustment : team.driverRankAdjustment;
      } else if (type2 === "sr") {
        value2 = team.srChange;
        adjustment = team.safetyRankAdjustment;
      }
    } else if (type2 === "dr") {
      value2 = currentDriver == null ? void 0 : currentDriver.drChange;
      adjustment = currentDriver == null ? void 0 : currentDriver.driverRankAdjustment;
    } else {
      value2 = currentDriver == null ? void 0 : currentDriver.srChange;
      adjustment = currentDriver == null ? void 0 : currentDriver.safetyRankAdjustment;
    }
    const rankObj = getRank();
    if (value2 != null && Number.isFinite(Number(value2)) && Number(value2) !== 0) {
      learnFromRace(rankObj, adjustment, Number(value2));
      return Number(value2);
    }
    return estimateFromAdjustment(rankObj, adjustment);
  }
  const rank2 = getRank();
  const change2 = getChange();
  return /* @__PURE__ */ jsxRuntimeExports.jsx("div", { className: getClassName(classes$1D.rankCard, className), children: rank2 && /* @__PURE__ */ jsxRuntimeExports.jsx(RankSquare, { rank: rank2, title: heading5, size, change: change2, allowSnapshotDelta: true }) });
}
'@

$script:NewReasonBox = @'
function ReasonBox({ reason, animation }) {/*LMU-RANK-PERCENT*/
  const { t: t2 } = useTranslation();
  function getImpactText() {
    switch (reason.impact) {
      case 1:
      case -1:
        return t2("Low");
      case 2:
      case -2:
        return t2("Mid");
      case 3:
      case -3:
        return t2("High");
      default:
        return t2("Zero");
    }
  }
  function formatReasonPct() {
    const direct = reason.change != null ? reason.change : reason.delta != null ? reason.delta : reason.percentage != null ? reason.percentage : reason.percent;
    if (direct != null && Number.isFinite(Number(direct)) && Number(direct) !== 0) {
      const rounded = Math.round(Number(direct) * 10) / 10;
      return (rounded > 0 ? "+" : "") + rounded.toFixed(1) + "%";
    }
    return null;
  }
  const reasonPct = formatReasonPct();
  return /* @__PURE__ */ jsxRuntimeExports.jsx(
    "div",
    {
      className: getClassName(classes$1B.reasonBox, classes$1B.enterAnimation),
      style: animation ? {
        "--reason-box-enter-delay": `${animation.index * 0.6 + animation.initialDelay}s`
      } : void 0,
      onAnimationEnd: (e2) => {
        var _a2;
        const elem = e2.target;
        const scrollContainer = (_a2 = elem.parentElement) == null ? void 0 : _a2.parentElement;
        if (scrollContainer) {
          scrollIntoViewBottom(elem, scrollContainer);
        }
      },
      children: /* @__PURE__ */ jsxRuntimeExports.jsx("span", { className: classes$1B.reasonContent, children: /* @__PURE__ */ jsxRuntimeExports.jsxs("span", { className: classes$1B.reasonText, children: [
        /* @__PURE__ */ jsxRuntimeExports.jsx("p", { cohinline: "", children: reason.reason }),
        /* @__PURE__ */ jsxRuntimeExports.jsxs(
          "div",
          {
            className: getClassName(classes$1B.impact, {
              [classes$1B.green]: reason.impact ? reason.impact > 0 : false,
              [classes$1B.red]: reason.impact ? reason.impact < 0 : false
            }),
            children: [
              /* @__PURE__ */ jsxRuntimeExports.jsx("span", { children: t2("Impact") }),
              /* @__PURE__ */ jsxRuntimeExports.jsxs("span", { className: classes$1B.impactValue, children: [
                getImpactText(),
                /* @__PURE__ */ jsxRuntimeExports.jsx(ImpactIcon, { reason, className: classes$1B.impactIcon }),
                reasonPct && /* @__PURE__ */ jsxRuntimeExports.jsx("span", {
                  style: {
                    marginLeft: "0.4rem",
                    fontWeight: 700,
                    color: reason.impact > 0 ? "#1eff6b" : reason.impact < 0 ? "#ff1e44" : "#fff"
                  },
                  children: reasonPct
                })
              ] })
            ]
          }
        )
      ] }) })
    }
  );
}
'@

$script:NewRankBreakdown = @'
function RankBreakdown({
  currentDriver,
  results: results2,
  drReasons,
  srReasons,
  steamId,
  userId,
  className
}) {/*LMU-RANK-PERCENT*/
  return /* @__PURE__ */ jsxRuntimeExports.jsxs("div", { className: getClassName(classes$1z.rankBreakdown, className), children: [
    /* @__PURE__ */ jsxRuntimeExports.jsxs("div", { className: classes$1z.rankSection, children: [
      /* @__PURE__ */ jsxRuntimeExports.jsx(
        RankCard,
        {
          className: classes$1z.rankCard,
          currentDriver,
          results: results2,
          steamId,
          nkId: userId,
          type: "dr",
          size: "small",
          reasons: drReasons
        }
      ),
      /* @__PURE__ */ jsxRuntimeExports.jsx(
        RankReasons,
        {
          reasons: drReasons,
          animation: {
            initialDelay: 0
          }
        }
      )
    ] }),
    /* @__PURE__ */ jsxRuntimeExports.jsxs("div", { className: classes$1z.rankSection, children: [
      /* @__PURE__ */ jsxRuntimeExports.jsx(
        RankCard,
        {
          className: classes$1z.rankCard,
          currentDriver,
          results: results2,
          steamId,
          nkId: userId,
          type: "sr",
          size: "small",
          reasons: srReasons
        }
      ),
      /* @__PURE__ */ jsxRuntimeExports.jsx(
        RankReasons,
        {
          reasons: srReasons,
          animation: {
            initialDelay: drReasons && drReasons.length > 0 ? drReasons.length * 0.7 : 0
          }
        }
      )
    ] })
  ] });
}
'@

# =====================================================================
# Race Weekend Conditions patch blocks
# =====================================================================

# Keep the offline car query on the event's full captured list while its snapshot is active.
$script:RwcAnchorCarListQuery = @'
function getCarsWithFilter(filter2) {
  const response = postJson(
    `${sessionsRestUrl}getAllAvailableVehicles`,
    filter2
  );
  return response.json();
}
'@

$script:RwcNewCarListQuery = @'
function getCarsWithFilter(filter2) {
  const snapshot = filter2 === "ActiveChampTemplate" ? lmuRwcReadSnapshot() : null;
  if (snapshot && Array.isArray(snapshot.eventCars) && snapshot.eventCars.length > 0) {
    return Promise.resolve(snapshot.eventCars);
  }
  const response = postJson(
    `${sessionsRestUrl}getAllAvailableVehicles`,
    filter2
  );
  return response.json();
}
'@

# Anchor 1: inject helper functions right after postTrack().
$script:RwcAnchorPostTrack = @'
function postTrack(id2) {
  return postText(`${raceRestUrl}track`, id2);
}
'@

$script:RwcNewPostTrack = @'
function postTrack(id2) {
  return postText(`${raceRestUrl}track`, id2);
}
/*LMU-RW-CONDITIONS*/
const lmuRwcStorageKey = "lmu-rwc-snapshot-v1";
const lmuRwcNodes = ["START", "NODE_25", "NODE_50", "NODE_75", "FINISH"];
function lmuRwcSessionType(type2) {
  const key2 = String(type2 || "").toUpperCase();
  if (key2 === "QUALIFYING" || key2 === "QUALIFY") return "QUALIFY";
  if (key2 === "PRACTICE" || key2 === "PRACTICE1") return "PRACTICE";
  if (key2 === "WARMUP") return "WARMUP";
  if (key2 === "RACE" || key2 === "RACE1") return "RACE";
  return null;
}
function lmuRwcCaptureSnapshotFromEvent(event2, gameTrack, registeredCar, cars) {
  const sessions2 = event2 && event2.configuration && Array.isArray(event2.configuration.sessions) ? event2.configuration.sessions : [];
  const eventCarVehNames = [];
  const eventCars = [];
  const seenEventCars = new Set();
  const eventClasses = new Set();
  const contentCars = event2 && event2.configuration && event2.configuration.content && Array.isArray(event2.configuration.content.cars) ? event2.configuration.content.cars : [];
  for (const contentCar of contentCars) {
    for (const subItem2 of contentCar.subItems || []) {
      if (!subItem2.veh) continue;
      const vehName = subItem2.veh.split("\\").pop();
      eventCarVehNames.push(vehName);
      const match = (cars || []).find((car2) => car2.vehFile && car2.vehFile.split("\\").pop() === vehName);
      if (match && !seenEventCars.has(vehName)) {
        seenEventCars.add(vehName);
        eventCars.push(__spreadProps(__spreadValues({}, match), { vehName }));
      }
      if (match && Array.isArray(match.classes)) {
        for (const classId of match.classes) {
          if (["Hypercar", "LMP2", "LMP2_ELMS", "LMP3", "GT3", "GTE"].includes(classId)) {
            eventClasses.add(classId);
          }
        }
      }
    }
  }
  const trackSceneDescs = [];
  const contentTrack = event2 && event2.configuration && event2.configuration.content ? event2.configuration.content.track : null;
  for (const subItem2 of contentTrack && contentTrack.subItems ? contentTrack.subItems : []) {
    if (subItem2.scn) trackSceneDescs.push(subItem2.scn);
  }
  if (trackSceneDescs.length === 0 && gameTrack && gameTrack.sceneDesc) {
    trackSceneDescs.push(gameTrack.sceneDesc);
  }
  const snapshot = {
    savedAt: Date.now(),
    trackSceneDescs,
    carVehFile: registeredCar && registeredCar.vehFile ? registeredCar.vehFile : null,
    eventCarVehNames,
    eventCars,
    eventClasses: Array.from(eventClasses),
    settings: event2 && event2.configuration && event2.configuration.settings ? event2.configuration.settings : {},
    sessions: sessions2.map((session2) => ({
      type: session2.type,
      duration: session2.duration,
      timeOfDay: session2.timeOfDay,
      weather: Array.isArray(session2.weather) ? session2.weather : []
    }))
  };
  try {
    localStorage.setItem(lmuRwcStorageKey, JSON.stringify(snapshot));
  } catch (e2) {
  }
  try {
    logToTraceFile("RWC capture: classes=[" + Array.from(eventClasses).join(",") + "] tracks=[" + trackSceneDescs.join(",") + "] allowedCars=" + eventCarVehNames.length + " matchedCars=" + eventCars.length + " registeredCar=" + (snapshot.carVehFile || "none"), "info");
  } catch (e2) {
  }
  return Array.from(eventClasses);
}
function lmuRwcFindSeasonForClasses(eventClasses, eventCars) {
  if (!eventClasses || eventClasses.length === 0) return null;
  const classMatches = (seasonClasses, classId) => {
    if (seasonClasses.includes(classId)) return true;
    if (classId === "LMP2" && seasonClasses.includes("LMP2_ELMS")) return true;
    if (classId === "LMP2_ELMS" && seasonClasses.includes("LMP2")) return true;
    return false;
  };
  const hasClass = (classId) => eventClasses.some((eventClass) => classMatches([eventClass], classId));
  const candidates = [];
  for (const series of [wec, elms, lmuOnTour]) {
    for (const season2 of series.seasons.slice().reverse()) {
      candidates.push(season2);
    }
  }
  const normalize = (value) => String(value || "").toUpperCase().replace(/[^A-Z0-9]/g, "");
  const carMatchesSeason = (car2, season2) => {
    const templateTag = normalize(season2.champTemplate);
    if ((car2.classes || []).some((classId) => normalize(classId) === templateTag)) return true;
    const path = normalize(car2.fullPathTree);
    const seriesTag = normalize(String(season2.champTemplate).replace(String(season2.year), ""));
    const seriesMatches = seriesTag === "LMUTOUR" ? path.includes("LMUTOUR") || path.includes("LMUONTOUR") : path.includes(seriesTag);
    return seriesMatches && path.includes(String(season2.year));
  };
  if (Array.isArray(eventCars) && eventCars.length > 0) {
    const fullMatch = candidates.find((season2) =>
      eventClasses.every((classId) => classMatches(season2.classes, classId)) &&
      eventCars.every((car2) => carMatchesSeason(car2, season2))
    );
    if (fullMatch) return fullMatch;
  }
  if (hasClass("GTE")) {
    return wec.seasons.find((season2) => season2.year === 2023) || null;
  }
  if (hasClass("LMP3")) {
    return elms.seasons.find((season2) => season2.year === 2025) || null;
  }
  return lmuOnTour.seasons[0] || null;
}
function lmuRwcFindBestCar(cars, snapshot) {
  if (!Array.isArray(cars) || cars.length === 0 || !snapshot) return null;
  const allowedNames = snapshot.eventCarVehNames || [];
  let pool = cars;
  if (allowedNames.length > 0) {
    pool = cars.filter((car2) => car2.vehFile && allowedNames.includes(car2.vehFile.split("\\").pop()));
  }
  pool = pool.slice().sort(orderCarsByYearThenCarClassThenManufacturerThenTeamThenLiverey);
  if (snapshot.carVehFile) {
    const vehName = snapshot.carVehFile.split("\\").pop();
    const registered = pool.find((car2) => car2.vehFile && car2.vehFile.split("\\").pop() === vehName);
    if (registered) return registered;
  }
  return pool.length > 0 ? pool[0] : null;
}
function lmuRwcReadSnapshot() {
  try {
    const raw = localStorage.getItem(lmuRwcStorageKey);
    if (!raw) return null;
    const snapshot = JSON.parse(raw);
    if (!snapshot || !snapshot.savedAt) return null;
    if (Date.now() - snapshot.savedAt > 6 * 60 * 60 * 1e3) return null;
    return snapshot;
  } catch (e2) {
    return null;
  }
}
function lmuRwcClearSnapshot() {
  try {
    localStorage.removeItem(lmuRwcStorageKey);
  } catch (e2) {
  }
}
function lmuRwcApplySnapshot() {
  return __async(this, null, function* () {
    const snapshot = lmuRwcReadSnapshot();
    if (!snapshot) return;
    const sessions2 = Array.isArray(snapshot.sessions) ? snapshot.sessions : [];
    const wanted = { PRACTICE: 0, QUALIFY: 0, WARMUP: 0, RACE: 0 };
    for (const session2 of sessions2) {
      const sessionType = lmuRwcSessionType(session2.type);
      if (sessionType) wanted[sessionType] = 1;
    }
    if (sessions2.length > 0) {
      try {
        const currentAmounts = yield getSessionAmounts();
        if (currentAmounts) {
          for (const sessionType of Object.keys(wanted)) {
            if (currentAmounts[sessionType] == null) continue;
            if (Number(currentAmounts[sessionType]) === wanted[sessionType]) continue;
            try {
              yield postSessionAmount(sessionType, wanted[sessionType]);
            } catch (e2) {
            }
          }
        }
      } catch (e2) {
      }
    }
    try {
      const preset = yield requestPreset();
      const player = preset && preset.Player;
      const gameOptions = player && player["Game Options"];
      const raceConditions = player && player["Race Conditions"];
      const setNumber = (target, key2, value2) => {
        if (!target || value2 == null || !Number.isFinite(Number(value2))) return;
        target[key2] = Number(value2);
      };
      const setBoolean = (target, key2, value2) => {
        if (!target || value2 == null) return;
        target[key2] = Boolean(value2);
      };
      const durationMinutes = (duration) => {
        const match = /^(?:(\d+)d)?\s*(?:(\d+)h)?\s*(?:(\d+)m)?\s*(?:(\d+)s)?$/.exec(String(duration || ""));
        if (!match) return null;
        const seconds = (Number(match[1] || 0) * 24 + Number(match[2] || 0)) * 3600 + Number(match[3] || 0) * 60 + Number(match[4] || 0);
        return seconds > 0 ? Math.round(seconds / 60) : null;
      };
      const lengthKeys = { PRACTICE: "practice length", QUALIFY: "qualifying length", WARMUP: "warmup length", RACE: "Race Time" };
      const startKeys = { PRACTICE: "Practice1StartingTime", QUALIFY: "QualifyingStartingTime", WARMUP: "WarmupStartingTime", RACE: "RaceStartingTime" };
      for (const session2 of sessions2) {
        const sessionType = lmuRwcSessionType(session2.type);
        if (!sessionType) continue;
        const minutes = durationMinutes(session2.duration);
        if (minutes != null && gameOptions) {
          gameOptions[lengthKeys[sessionType]] = minutes;
          if (sessionType === "RACE") {
            gameOptions["Race Length"] = minutes / 1440;
            gameOptions["Race Finish Criteria"] = 2;
          }
        }
        const timeMatch = /^(\d{1,2})h(?:(\d{1,2})m)?/i.exec(String(session2.timeOfDay || ""));
        if (timeMatch && raceConditions) {
          const startMinutes = Number(timeMatch[1]) * 60 + Number(timeMatch[2] || 0);
          if (startMinutes >= 0 && startMinutes < 1440) raceConditions[startKeys[sessionType]] = startMinutes;
        }
      }
      const settings2 = snapshot.settings || {};
      setNumber(gameOptions, "Damage Multiplier", settings2.damageMultiplier);
      setNumber(gameOptions, "Fuel Consumption Multiplier", settings2.fuelConsumptionMultiplier);
      setNumber(gameOptions, "Tire Wear Multiplier", settings2.tyreWearMultiplier);
      setBoolean(gameOptions, "Tire Warmers", settings2.tyreWarmers);
      setBoolean(gameOptions, "Fixed Setups", settings2.fixedSetup);
      if (settings2.tires) {
        if (settings2.tires.limitedTireRules != null && gameOptions && Object.prototype.hasOwnProperty.call(gameOptions, "Limited Tire Rules")) {
          gameOptions["Limited Tire Rules"] = settings2.tires.limitedTireRules;
        }
        setNumber(gameOptions, "Limited Tire Rules Tires Available In Garage", settings2.tires.availableTires);
      }
      setNumber(raceConditions, "Track Limits Points Allowed", settings2.trackLimitsPointsAllowed);
      setNumber(raceConditions, "Track Limits Rules", settings2.trackLimitsRule);
      setNumber(raceConditions, "PrivateQualifying", settings2.privateQualifying);
      setNumber(raceConditions, "Formation Lap", settings2.multiFormationLap);
      setNumber(player && player["Mechanical Failures"], "Failure Rate", settings2.mechanicalFailures);
      if (player) yield applyPreset(preset);
    } catch (e2) {
    }
    let currentWeather = null;
    try {
      currentWeather = yield getWeatherSettings();
    } catch (e2) {
    }
    let weatherApplied = false;
    for (const sessionType of Object.keys(wanted)) {
      const source = sessions2.find((s2) => lmuRwcSessionType(s2.type) === sessionType && s2.weather && s2.weather.length > 0);
      const targetWeather = currentWeather && currentWeather[sessionType];
      if (!source || !targetWeather) continue;
      weatherApplied = true;
      const nodes2 = source.weather.slice().sort((a2, b2) => String(a2.startTime).localeCompare(String(b2.startTime)));
      for (let i2 = 0; i2 < lmuRwcNodes.length && i2 < nodes2.length; i2++) {
        const nodeName = lmuRwcNodes[i2];
        const fromNode = nodes2[i2];
        const curNode = targetWeather[nodeName];
        if (!curNode) continue;
        const values2 = {
          WNV_SKY: Number(fromNode.sky),
          WNV_RAIN_CHANCE: Number(fromNode.rainChange != null ? fromNode.rainChange : fromNode.rainChance),
          WNV_TEMPERATURE: Number(fromNode.temperature)
        };
        for (const key2 of Object.keys(values2)) {
          const value2 = values2[key2];
          if (!Number.isFinite(value2) || !curNode[key2]) continue;
          if (Number(curNode[key2].currentValue) === value2) continue;
          try {
            yield postWeatherSetting({ sessionType, node: nodeName, key: key2, value: value2 });
          } catch (e2) {
          }
        }
      }
    }
    if (weatherApplied) {
      try {
        yield postSessionSetting("SESSSET_weather", 4);
      } catch (e2) {
      }
    }
    lmuRwcClearSnapshot();
  });
}
'@

# Anchor 2: online event overview - add the click handler before renderFooterButtons().
$script:RwcAnchorFooterHandler = @'
  function renderFooterButtons() {
    if (shouldUpsale(gameTrack, registeredCar, availableCars)) {
'@

$script:RwcNewFooterHandler = @'
  const lmuRwcQueryClient = useQueryClient();
  const handleLmuRwcClick = () => __async(this, null, function* () {
    const eventClasses = lmuRwcCaptureSnapshotFromEvent(event2, gameTrack, registeredCar, cars);
    const lmuRwcEventSnapshot = lmuRwcReadSnapshot();
    const season2 = lmuRwcFindSeasonForClasses(eventClasses, lmuRwcEventSnapshot && lmuRwcEventSnapshot.eventCars);
    try {
      logToTraceFile("RWC season: " + (season2 ? season2.champTemplate : "no match, keeping current"), "info");
    } catch (e2) {
    }
    if (season2) {
      try {
        yield setCurrentChampionshipTemplate(season2.champTemplate);
        const defaultPreset = yield getDefaultPresetForTrack();
        yield applyPreset(defaultPreset);
        yield lmuRwcQueryClient.invalidateQueries();
        const templateCars = yield getCarsWithFilter("ActiveChampTemplate");
        lmuRwcQueryClient.setQueryData(["car-list", "ActiveChampTemplate"], templateCars);
        const wantedCar = lmuRwcFindBestCar(templateCars, lmuRwcEventSnapshot);
        try {
          logToTraceFile("RWC direct car select: templateCars=" + (templateCars ? templateCars.length : "none") + " chosen=" + (wantedCar ? wantedCar.vehicle : "none"), "info");
        } catch (e2) {
        }
        if (wantedCar) {
          yield postCar(wantedCar.id);
        }
        const sessionSetup = yield getSessionSetup();
        lmuRwcQueryClient.setQueryData(["session-setup"], sessionSetup);
      } catch (e2) {
        try {
          logToTraceFile("RWC direct car select failed: " + String(e2), "error");
        } catch (e3) {
        }
      }
    }
    navigate(singleplayerViewUrl);
  });
  function renderFooterButtons() {
    if (shouldUpsale(gameTrack, registeredCar, availableCars)) {
'@

# Anchor 3: footer JSX - insert the button before Join Practice.
$script:RwcAnchorFooterJsx = @'
      return /* @__PURE__ */ jsxRuntimeExports.jsxs(jsxRuntimeExports.Fragment, { children: [
        (!split || event2.teamEvent) &&
'@

$script:RwcNewFooterJsx = @'
      return /* @__PURE__ */ jsxRuntimeExports.jsxs(jsxRuntimeExports.Fragment, { children: [
        /* @__PURE__ */ jsxRuntimeExports.jsx(Button, { onClick: handleLmuRwcClick, type: "secondary", style: { flexShrink: 0, marginRight: "0" }, children: "Practice offline" }),
        (!split || event2.teamEvent) &&
'@

# Anchor 7: even spacing for the extra footer button (stock CSS only spaces the first).
$script:RwcAnchorFooterContainer = @'
    /* @__PURE__ */ jsxRuntimeExports.jsx("div", { className: classes$2_.buttons, children: buttons2 })
'@

$script:RwcNewFooterContainer = @'
    /* @__PURE__ */ jsxRuntimeExports.jsx("div", { className: classes$2_.buttons, style: { gap: "1rem" }, children: buttons2 })
'@

# Anchor 4: apply the snapshot in the settings overview loader, AFTER series/track/car
# defaults are in place (the track-select screen auto-selects an initial track, so
# applying there would consume the snapshot before the user picks the real track).
$script:RwcAnchorSettingsLoader = @'
    yield applyPreset(sessionPreset);
    uiQueryClient.setQueryData([requestPresetQueryKey], sessionPreset);
    return {
      sessionPreset,
      trackDefaultPreset,
'@

$script:RwcNewSettingsLoader = @'
    yield applyPreset(sessionPreset);
    let lmuRwcFinalPreset = sessionPreset;
    try {
      yield lmuRwcApplySnapshot();
      lmuRwcFinalPreset = yield requestPreset();
    } catch (e2) {
    }
    uiQueryClient.setQueryData([requestPresetQueryKey], lmuRwcFinalPreset);
    return {
      sessionPreset: lmuRwcFinalPreset,
      trackDefaultPreset,
'@

# Anchor 5: auto-select the online event's track on the track-select screen.
$script:RwcAnchorInitialTrack = @'
  const trackToSelect = reactExports.useMemo(() => {
    if (!tracks || !selectedTrack) {
      return null;
    }
    const isTrackInList = tracks.some(
'@

$script:RwcNewInitialTrack = @'
  const trackToSelect = reactExports.useMemo(() => {
    if (!tracks || !selectedTrack) {
      return null;
    }
    const lmuRwcSnapshot = lmuRwcReadSnapshot();
    if (lmuRwcSnapshot && lmuRwcSnapshot.trackSceneDescs && lmuRwcSnapshot.trackSceneDescs.length > 0) {
      const wantedDescs = lmuRwcSnapshot.trackSceneDescs.map((d2) => String(d2).toLowerCase());
      if (wantedDescs.includes(String(selectedTrack.sceneDesc).toLowerCase())) {
        return null;
      }
      for (const desc of wantedDescs) {
        const wanted = tracks.find((t2) => String(t2.sceneDesc).toLowerCase() === desc);
        if (wanted) return wanted;
      }
      return null;
    }
    const isTrackInList = tracks.some(
'@

# Anchor 6: auto-select the registered car (same category) on the car-select screen.
$script:RwcAnchorCarSelect = @'
  reactExports.useEffect(() => {
    if (!cars || !selectedCar) {
      return;
    }
    const allowedCustoms = customCars.filter(
'@

$script:RwcNewCarSelect = @'
  reactExports.useEffect(() => {
    if (!cars || cars.length === 0) {
      return;
    }
    const lmuRwcSnapshot = lmuRwcReadSnapshot();
    if (lmuRwcSnapshot) {
      const allowedNames = lmuRwcSnapshot.eventCarVehNames || [];
      let pool = cars;
      if (allowedNames.length > 0) {
        pool = cars.filter((car2) => allowedNames.includes(car2.vehFile.split("\\").pop()));
      }
      pool = pool.slice().sort(orderCarsByYearThenCarClassThenManufacturerThenTeamThenLiverey);
      let wantedCar = null;
      if (lmuRwcSnapshot.carVehFile) {
        const vehName = lmuRwcSnapshot.carVehFile.split("\\").pop();
        wantedCar = pool.find((car2) => car2.vehFile.split("\\").pop() === vehName) || null;
      }
      if (!wantedCar && pool.length > 0) {
        wantedCar = pool[0];
      }
      try {
        logToTraceFile("RWC car select: cars=" + cars.length + " allowed=" + allowedNames.length + " pool=" + pool.length + " current=" + (selectedCar ? selectedCar.id : "none") + " chosen=" + (wantedCar ? wantedCar.vehicle : "none"), "info");
      } catch (e2) {
      }
      if (wantedCar && (!selectedCar || selectedCar.id !== wantedCar.id)) {
        handleSelectCar(wantedCar);
        setSelectedCustomLivery(void 0);
        return;
      }
    }
    if (!selectedCar) {
      return;
    }
    const allowedCustoms = customCars.filter(
'@

# =====================================================================
# Patch engine
# =====================================================================

function ConvertTo-FlexiblePattern {
  param([string]$Literal)
  $parts = $Literal -split "`r?`n"
  return (($parts | ForEach-Object { [regex]::Escape($_) }) -join '\r?\n')
}

function Invoke-LiteralPatch {
  param(
    [string]$Js,
    [string]$Anchor,
    [string]$Replacement,
    [string]$Name
  )
  $pattern = ConvertTo-FlexiblePattern $Anchor
  $matches = [regex]::Matches($Js, $pattern)
  if ($matches.Count -ne 1) {
    throw "$Name anchor found $($matches.Count) times (expected exactly 1). Game UI may have changed - update this mod."
  }
  $m = $matches[0]
  return $Js.Remove($m.Index, $m.Length).Insert($m.Index, $Replacement)
}

function Patch-RankPercent {
  param([string]$Js, [switch]$Force)
  if ($Js.Contains($script:RankMarker) -and -not $Force) {
    Write-ModLog "Rank Percent: already installed, skipping."
    return $Js
  }
  Write-ModLog "Rank Percent: applying..."

  $replacements = @(
    @{
      Pattern = 'function RankSquare\(\{[\s\S]*?\n\}\n(?=const eventJokerCardsOne)'
      Replacement = $script:NewRankSquare
      Name = "RankSquare"
    },
    @{
      Pattern = 'function RankCard\(\{[\s\S]*?\n\}\n(?=const impactIcon\$1)'
      Replacement = $script:NewRankCard
      Name = "RankCard"
    },
    @{
      Pattern = 'function ReasonBox\(\{[\s\S]*?\n\}\n(?=const rankReasons)'
      Replacement = $script:NewReasonBox
      Name = "ReasonBox"
    },
    @{
      Pattern = 'function RankBreakdown\(\{[\s\S]*?\n\}\n(?=const podiumDriverWithPointsUpdate)'
      Replacement = $script:NewRankBreakdown
      Name = "RankBreakdown"
    }
  )

  $patched = $Js
  foreach ($item in $replacements) {
    $match = [regex]::Match($patched, $item.Pattern)
    if (-not $match.Success) {
      throw "$($item.Name) function not found. Game UI may have changed - update this mod."
    }
    $patched = $patched.Remove($match.Index, $match.Length).Insert($match.Index, $item.Replacement)
  }
  return $patched
}

function Patch-RaceWeekend {
  param([string]$Js, [switch]$Force)
  if ($Js.Contains($script:RwcMarker) -and -not $Force) {
    Write-ModLog "Race Weekend Conditions: already installed, skipping."
    return $Js
  }
  Write-ModLog "Race Weekend Conditions: applying..."

  $Js = Invoke-LiteralPatch -Js $Js -Anchor $script:RwcAnchorCarListQuery -Replacement $script:RwcNewCarListQuery -Name "RWC event car-list query"
  $Js = Invoke-LiteralPatch -Js $Js -Anchor $script:RwcAnchorPostTrack -Replacement $script:RwcNewPostTrack -Name "RWC helpers"
  $Js = Invoke-LiteralPatch -Js $Js -Anchor $script:RwcAnchorFooterHandler -Replacement $script:RwcNewFooterHandler -Name "RWC event overview handler"
  $Js = Invoke-LiteralPatch -Js $Js -Anchor $script:RwcAnchorFooterJsx -Replacement $script:RwcNewFooterJsx -Name "RWC footer button JSX"
  $Js = Invoke-LiteralPatch -Js $Js -Anchor $script:RwcAnchorSettingsLoader -Replacement $script:RwcNewSettingsLoader -Name "RWC settings loader apply"
  $Js = Invoke-LiteralPatch -Js $Js -Anchor $script:RwcAnchorInitialTrack -Replacement $script:RwcNewInitialTrack -Name "RWC track auto-select"
  $Js = Invoke-LiteralPatch -Js $Js -Anchor $script:RwcAnchorCarSelect -Replacement $script:RwcNewCarSelect -Name "RWC car auto-select"
  $Js = Invoke-LiteralPatch -Js $Js -Anchor $script:RwcAnchorFooterContainer -Replacement $script:RwcNewFooterContainer -Name "RWC footer spacing"
  return $Js
}

# =====================================================================
# Install / restore orchestration
# =====================================================================

function Install-LmuMods {
  param(
    [string]$GameRoot = "",
    [string[]]$Mods = @("rank", "raceweekend"),
    [switch]$WhatIf,
    [switch]$Force
  )
  $ErrorActionPreference = "Stop"
  $BackupDir = Join-Path $script:LMUPluginRoot "backup"

  $valid = @("rank", "raceweekend")
  $Mods = @($Mods | ForEach-Object { "$_".ToLowerInvariant() } | Select-Object -Unique)
  foreach ($m in $Mods) {
    if ($valid -notcontains $m) { throw "Unknown mod '$m'. Valid: $($valid -join ', ')." }
  }
  if ($Mods.Count -eq 0) { throw "Select at least one mod to install." }

  Write-ModLog "LMU Mods installer"
  Write-ModLog "Close Le Mans Ultimate before installing."

  $lmu = Find-LmuRoot -Hint $GameRoot
  $uiZip = Join-Path $lmu "Bin\UI.zip"
  Write-ModLog "Game: $lmu"

  if (Get-Process -Name "Le Mans Ultimate","LeMansUltimate","rFactor2" -ErrorAction SilentlyContinue) {
    throw "LMU appears to be running. Close it, then run install again."
  }

  New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
  Add-Type -AssemblyName System.IO.Compression
  Add-Type -AssemblyName System.IO.Compression.FileSystem

  $jsName = $null
  $jsText = $null
  $zip = [System.IO.Compression.ZipFile]::OpenRead($uiZip)
  try {
    $candidates = @($zip.Entries | Where-Object {
      ($_.FullName -replace '\\', '/') -like "start/assets/app-*.js" -and
      ($_.FullName -replace '\\', '/') -notlike "*.map"
    })
    foreach ($entry in $candidates) {
      $sr = New-Object System.IO.StreamReader($entry.Open())
      try {
        $text = $sr.ReadToEnd()
      } finally {
        $sr.Dispose()
      }
      if ($text.Contains("function RankSquare({")) {
        $jsName = $entry.FullName
        $jsText = $text
        break
      }
    }
    if (-not $jsName) { throw "Could not find app JS with RankSquare inside UI.zip." }
    Write-ModLog "Patching entry: $jsName ($([math]::Round($jsText.Length/1MB,1)) MB)"
  } finally {
    $zip.Dispose()
  }

  $utf8NoBom = New-Object System.Text.UTF8Encoding $false
  $backupJs = Join-Path $BackupDir (($jsName -replace '[\\/]', '_') + ".bak")
  if (-not (Test-Path $backupJs)) {
    if ($jsText.Contains($script:RankMarker) -or $jsText.Contains($script:RwcMarker)) {
      throw "UI.zip is already patched and no clean backup exists. Restore via Steam Verify, then re-run install."
    }
    [System.IO.File]::WriteAllText($backupJs, $jsText, $utf8NoBom)
    Write-ModLog "Backup: $backupJs"
  } else {
    Write-ModLog "Backup already exists, keeping original."
  }

  if ($Force) {
    Write-ModLog "Force: patching from clean backup (reinstalls only the selected mods)."
    $jsText = [System.IO.File]::ReadAllText($backupJs, $utf8NoBom)
  }

  @{
    gameRoot = $lmu
    uiZip = $uiZip
    jsEntry = $jsName
    mods = $Mods
    installedAt = (Get-Date).ToString("o")
  } | ConvertTo-Json | Set-Content -Path (Join-Path $BackupDir "install-meta.json") -Encoding UTF8

  $patched = $jsText
  if ($Mods -contains "rank") { $patched = Patch-RankPercent -Js $patched -Force:$Force }
  if ($Mods -contains "raceweekend") { $patched = Patch-RaceWeekend -Js $patched -Force:$Force }

  if ($patched -eq $jsText) {
    Write-ModLog "Nothing to do - selected mods already installed. Use -Force to reinstall from backup."
    return
  }

  if ($WhatIf) {
    Write-ModLog "WhatIf: patch OK ($($patched.Length) chars). Not writing UI.zip."
    return
  }

  $bytes = $utf8NoBom.GetBytes($patched)
  Write-ModLog "Writing patched JS into UI.zip (may take a few minutes for a ~1 GB archive)..."
  Update-ZipEntry -ZipPath $uiZip -EntryName $jsName -Bytes $bytes

  Write-ModLog ""
  Write-ModLog "Installed."
  if ($Mods -contains "rank") {
    Write-ModLog "Rank Percent: open Profile - rank badges show e.g. 42%. Post-race cards show +/- change."
  }
  if ($Mods -contains "raceweekend") {
    Write-ModLog "Race Weekend Conditions: on an online event overview click 'Practice offline' (before Join Practice)."
    Write-ModLog "  Matching season, track and car are preselected. All event sessions, durations, weather"
    Write-ModLog "  and supported difficulty settings are copied. Review and Drive."
  }
  Write-ModLog "Uninstall: .\uninstall.ps1 or the 'Restore original UI' button."
}

function Restore-LmuMods {
  $ErrorActionPreference = "Stop"
  $BackupDir = Join-Path $script:LMUPluginRoot "backup"
  $MetaPath = Join-Path $BackupDir "install-meta.json"

  if (-not (Test-Path $MetaPath)) {
    throw "No install-meta.json in backup\. Run install first, or restore UI.zip via Steam Verify."
  }

  $meta = Get-Content $MetaPath -Raw | ConvertFrom-Json
  $uiZip = $meta.uiZip
  $jsEntry = $meta.jsEntry
  $backupJs = Join-Path $BackupDir (($jsEntry -replace '[\\/]', '_') + ".bak")

  if (-not (Test-Path $backupJs)) { throw "Backup JS missing: $backupJs" }
  if (-not (Test-Path $uiZip)) { throw "UI.zip not found: $uiZip" }

  if (Get-Process -Name "Le Mans Ultimate","LeMansUltimate","rFactor2" -ErrorAction SilentlyContinue) {
    throw "LMU appears to be running. Close it, then run uninstall again."
  }

  Add-Type -AssemblyName System.IO.Compression
  Add-Type -AssemblyName System.IO.Compression.FileSystem

  $bytes = [System.IO.File]::ReadAllBytes($backupJs)
  Write-ModLog "Restoring $jsEntry into $uiZip ..."
  Update-ZipEntry -ZipPath $uiZip -EntryName $jsEntry -Bytes $bytes
  Write-ModLog "Uninstalled. Original UI restored."
}
