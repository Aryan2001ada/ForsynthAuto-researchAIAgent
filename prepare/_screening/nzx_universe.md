# NZX listed universe — static substrate

This file is the static input to Loop 1 (`/screen`). The screener subagent reads this file to enumerate the NZX universe; WebFetch and WebSearch are used only for per-candidate verification (transcript availability, analyst count), NOT for enumerating the universe.

**Refresh cadence:** quarterly, or before each pitch round. Manually maintained. Do not let an agent populate this file (the screener does NOT have write access to this path).

---

PLACEHOLDER. Pre-populate before running `/screen`.

## Format

```
| Ticker | Company name | Sector | Market cap (NZD m) | Avg daily turnover (NZD k) | Analyst count (rough) | IR page URL |
| ------ | ------------ | ------ | ------------------ | -------------------------- | --------------------- | ----------- |
| ABC    | Example Co   | Health | 1,200              | 800                        | 6                     | https://... |
```

Sources to copy from:
- NZX listed-companies index
- Forsyth Barr / Jarden coverage lists
- Most recent NZ Herald or Sharesight market data dumps

The screener subagent's job is to filter THIS list against the CONFIG criteria, not to discover companies. If a company isn't in this file, the screener won't surface it.

## Sectors to consider

NZ market is small. Realistic sectors:
- Health & life sciences
- Utilities & infrastructure
- Banks & financial services
- Consumer staples / discretionary
- Tourism & travel
- Tech (limited — Xero, Pushpay, Vista; some thinly traded)
- Property
- Materials & energy
- Telecoms

Cross-listed ASX names (e.g., a2 Milk, F&P Healthcare) count as NZX for the purposes of this competition.
