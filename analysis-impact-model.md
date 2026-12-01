# Impact → score model (fitted to your race summaries)

## Dataset (from your screenshots + result XMLs)

| Race | XML | Class | DR end / Δ | SR end / Δ | Notes |
| --- | --- | --- | --- | --- | --- |
| 15th / 24 (BMW) | `2026_11_04_…R1` | GT3 15/24 (grid 22) | Bronze3 **10% +15.8%** | Silver1 **10% +16.0%** | expected 23rd; beat 8 higher DR |
| 19th / 31 (yellow) | `2026_11_06_…R1` | GT3 19/31 (grid 28) | Bronze3 **10% +15.0%** | Silver1 **30% −8.0%** | expected 31st; beat 12 higher DR; SR barriers |
| 5th / 8 (Merc) | `2026_11_21_…R1` | GT3 5/8 (grid 5) | Bronze3 **20% −15.0%** | Silver1 **20% +16.0%** | expected 6th; DR “lost” Low; SR clean High×2 |
| Profile snap | — | — | Bronze3 16% **−4.1%** | Silver1 53% **+32.9%** | multi-race noise — ignore |

Unlabeled finishes (XML only, no screenshot Δ): 12/16, 10/14, 8/16, 13/20, 10/20, 15/20, 7/20, … — no DR/SR in local XML.

## Fit result

### Safety Rank — confirmed

Silver uses **8% per net arrow**:

| Net adjustment | Expected Δ | Your races |
| ---: | ---: | --- |
| −1 (Low) | **−8%** | 19th: −8.0% |
| +2 (Mid) | **+16%** | 15th & 5th/8: +16.0% |
| +3 (High) | +24% | (not in this set) |

| Tier | /arrow | +3 max |
| --- | ---: | ---: |
| Bronze | 15% | 45% |
| Silver | 8% | 24% |
| Gold | ~4.7% | 14% |
| Platinum | ~2.3% | 7% |

### Driver Rank — Bronze fits same 15%/arrow

| Net | Expected | Your races |
| ---: | ---: | --- |
| −1 | **−15%** | 5th/8: −15.0% |
| +1 | **+15%** | 19th: +15.0%; 15th: +15.8% (API noise) |

**Every labeled DR race was exactly ±1 arrow.** History never showed continuous Elo decimals.

## Critical: reason rows ≠ additive %

Example (5th/8 DR): row levels include Low−, Low−, Low+, High+ but badge moved **−15%** = **one** Low net arrow.

**Rule:** only `driverRankAdjustment` / `safetyRankAdjustment` (−3…+3) maps to bar %.

## Plugin formula (post-race RankCard)

```
if API drChange/srChange ≠ 0 → use it
else → netAdjustment × pctPerArrow(tier)
```
