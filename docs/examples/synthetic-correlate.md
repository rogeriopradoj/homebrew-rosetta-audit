# Rosetta Audit — Correlate

Version 0.7.0-dev · 2026-12-27T17:46:16Z · View: grouped

**Usable samples: 3/3** · **Distinct translated instances: 4**

6 sightings across 3 positive samples. Each translated instance counts once per window.

A translated helper does not establish main translation.

## Summary

### Observation window

| Metric | Count |
|---|---:|
| Requested samples | 3 |
| Pause (seconds) | 1 |
| Usable samples | 3 |
| Samples with translation | 3 |
| Peak translated processes in one sample | 3 |
| Translated sightings | 6 |
| Distinct translated instances | 4 |
| Repeat sightings | 2 |

### Process coverage

| Metric | Count |
|---|---:|
| Readable rows across all samples | 7 |
| Unreadable rows | 0 |
| Rows with absolute paths | 7 |
| Rows inside app bundles | 7 |

### Applications

| Metric | Count |
|---|---:|
| Applications | 6 |
| Intel mains | 2 |
| Apps with Intel components | 1 |
| Unknown mains | 0 |
| Partial inventory (0/1) | 0 |

### Application coverage

| Metric | Count |
|---|---:|
| Translated main | 1 |
| Translated Intel-only main | 1 |
| Translated helper | 1 |
| Helpers only | 1 |
| No matched observation | 4 |

### Translated instances

| Metric | Count |
|---|---:|
| Main executables | 2 |
| Helpers | 2 |

### Matched instances by disk architecture

| Metric | Count |
|---|---:|
| Intel-only | 4 |
| Universal | 0 |
| Architecture needs review | 0 |

### Unmatched instances

| Metric | Count |
|---|---:|
| Unresolved inside app | 0 |
| App outside inventory | 0 |
| Outside app bundles | 0 |
| Path unavailable | 0 |

## Evidence by application

Main and helper counts refer to distinct translated instances.

| ID | Name | Main | Helpers | Unresolved | Main on disk | Intel files | Review |
|---:|---|---:|---:|---:|---|---:|---:|
| 1 | ARM test ü.app | 0 | 2 | 0 | arm64 | 1 | 0 |
| 2 | Intel.app | 2 | 0 | 0 | intel | 0 | 0 |
| 3 | Legacy.app | 0 | 0 | 0 | i386 | 0 | 0 |
