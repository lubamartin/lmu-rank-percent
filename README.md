# LMU Mods

Two mods for **Le Mans Ultimate**, installed by patching the game UI (`Bin\UI.zip`):

| Mod | What you get |
| --- | --- |
| **Rank Percent** | DR/SR percentages on every rank badge (profile, menus) and post-race `+/-%` deltas, using values the game already has locally. No RaceControl calls, no scraping. |
| **Race Weekend Conditions** | A **Practice offline** button on the online event overview: copies the event's conditions, preselects the track and your registered car, and applies weather + session lengths automatically. |

## Install (graphical, ~2–5 min)

1. **Quit LMU completely.**
2. Unzip this package somewhere convenient.
3. Double-click **`Install Mods.bat`**.
4. Tick the mods you want, check the detected game folder, click **Install selected mods**.

The GUI also has **Restore original UI** to remove all mods.

## Install (command line)

```powershell
cd "path\to\LMU_Mods"
Set-ExecutionPolicy -Scope Process Bypass

.\install.ps1                          # both mods
.\install.ps1 -Mods rank               # only Rank Percent
.\install.ps1 -Mods raceweekend        # only Race Weekend Conditions
```

Optional if Steam autodetection fails:

```powershell
.\install.ps1 -GameRoot "E:\SteamLibrary\steamapps\common\Le Mans Ultimate"
```

Re-running is safe: already-installed mods are skipped. `-Force` reinstalls the selected mods from the clean backup.

## Using Race Weekend Conditions

1. Open the online event's **overview** screen. **Register with your car first** if you want that exact car preselected.
2. Click **Practice offline** — it sits before **Join Practice**.
3. The mod first selects a season that contains **all of the event's cars**. If none matches, GTE selects WEC 2023, LMP3 selects ELMS 2025, and all other combinations select LMU On Tour.
4. In the Race Weekend section:
   - The event's **track is auto-selected** (as long as the season includes it).
   - Your **registered car** is auto-selected — or, if you didn't register, the best/newest variant among cars allowed by both the event and selected season. Pick a different one any time.
5. Session, difficulty and weather setup are applied automatically right before the settings overview opens.
6. Every session present in the online event is enabled with its own **duration, start time when available, and forecast**. Sessions absent from the event are disabled.
7. Review the settings (weather mode is set to **Scripted**) and click Drive.

What gets copied:

- Practice, qualifying, warmup and race durations, start times, and sky/rain/temperature at all 5 weather nodes per session
- Damage, fuel, tyre wear/warmers, fixed setups, mechanical failures, limited tyres, track limits, qualifying type and formation lap
- Track and car preselection, plus the matching series/season

RealRoad presets, AI settings and grid position are deliberately left alone.

Notes:

- If the track isn't included in the auto-selected season, pick it manually (or try the LMU On Tour series for US tracks).
- The snapshot expires after **6 hours** and is cleared once applied.

## Uninstall

GUI: **Restore original UI**. Or:

```powershell
.\uninstall.ps1
```

Or Steam → Le Mans Ultimate → Properties → Installed Files → Verify integrity (restores `UI.zip`).

## Technical notes

- Patches `Bin\UI.zip` → `start/assets/app-*.js` (RankSquare/RankCard for rank; online event overview footer + track-select hook for race weekend).
- First install stores a clean JS backup under `backup\`.
- A game update that replaces `UI.zip` removes the patch — run the installer again.
- If Studio 397 renames/refactors the patched components, the installer will error; the anchors need a refresh for that game build.
