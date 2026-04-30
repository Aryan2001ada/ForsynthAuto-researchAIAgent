# Active wave configuration

Read by `/wave` and `/promote-proxy` to identify the current wave number and philosophies in play.

PLACEHOLDER — overwrite when launching wave 1. Format:

```
wave: 1
philosophies:
  - <philosophy_slug_1>
  - <philosophy_slug_2>
  - <philosophy_slug_3>
  - <philosophy_slug_4>

ticker: <chosen ticker>
proxy_version: v0
notes: <one line on why these philosophies for this wave>
```

The `wave: NNN` header is parsed by `/promote-proxy` and the PreToolUse hook to validate the one-shot proxy-write token. Don't change the header format.

Each philosophy slug must correspond to a file at `program/philosophies/<slug>.md`. The /wave pre-flight check aborts if any philosophy file is missing.

Philosophies are METHODS OF INDEPENDENT CONTACT (track-the-operating-metric-no-one-publishes, read-the-footnote-everyone-skips, find-the-management-language-that-shifted, price-the-bear-case-with-a-number, imagine-holding-the-position-six-months), NOT valuation styles (dcf_heavy, comps_first). See CLAUDE.md.
