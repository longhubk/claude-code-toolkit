# Benchmarks

Where the numbers on the [README banner](../README.md) come from. All measured on the author's machine during real work;
project names and code identifiers are anonymised.

## 1. Graphify — code questions with and without a code graph (2026-12-08)

### Setup

| Item | Value |
|---|---|
| Model | Claude Opus 5.5, headless `claude -p`, same for every arm |
| Codebase | Production NestJS backend (TypeScript): `src/` only — 1,915 files, 16,388 graph nodes, 40,131 edges |
| Same for all arms | Same `CLAUDE.md`, same rtk hook; MCP servers, subagents, Edit / Write, Web and Skills disabled to reduce noise |
| **A** | No graph — `rg` / `sed` only |
| **B** | `graphify` command + Graphify's **stock** prompt rule ("only read the lines the graph points to") |
| **C** | `graphify` command + **toolkit** rule ([`rules/code-search.md`](../rules/code-search.md)): *graph to FIND, read code to CONCLUDE* — read the whole function around each hit, check every file when a pattern repeats, plain `rg` for narrow questions |
| Runs | 3 per task per arm; A and B in parallel pairs so prompt caching is equal |
| Graph build | ~1 min, offline, no LLM cost (`--code-only`); rebuilt automatically per commit by [`bin/graphify.sh`](../bin/graphify.sh) |

Tasks (read-only; reference answers prepared beforehand with grep + reading code):

1. **Impact analysis** — "if I change the parameters of function X, what must change?"
   Reference: 4 direct callers, 3 indirect callers through a factory chain, 1 test file.
2. **Flow understanding** — "how does soft delete work?" across 8 entities.
   Reference has 6 points: which entities, the filter hook, the admin bypass, an API-client bypass on 4 entities, 4 restore routes,
   one middleware that is never called.

### Results (median of 3 runs)

| Task | Arm | Total tokens | Cache read | Cache write | Output | Turns | Seconds | Avg cost (USD) | Score |
|---|---|---|---|---|---|---|---|---|---|
| 1 | A no graph | 283k | 269k | 12.5k | 2.3k | 6 | 97 | 0.302 | 3/3 complete |
| 1 | B graph, stock rule | 233k (−18%) | 223k | 10.6k | 2.3k | 5 | 94 | 0.270 (−11%) | 3/3 complete |
| 2 | A no graph | 512k | 484k | 30.0k | 2.8k | 10 | 106 | 0.365 | 17/18 |
| 2 | B graph, stock rule | 254k (−50%) | 237k | 26.0k | 1.6k | 5 | 91 | 0.269 (−26%) | 15.5/18 |
| 2 | **C graph, toolkit rule** | **377k (−26%)** | 355k | 22.3k | 2.3k | 7 | 87 | **0.326 (−11%)** | **18/18** |

Task 2 scoring (6 points × 3 runs): A 6 / 5 / 6 · B 5 / 6 / 4.5 (B kept missing the API-client bypass) · C 6 / 6 / 6.
C also found a detail neither A nor B reported: an "acts like admin" role setting that only 6 of the 8 entities honour (verified with grep afterwards).

### What it means

- **The stock "read only what the graph shows" rule saves the most tokens but misses details** (B: −50% tokens, 15.5/18).
- **The toolkit rule keeps full accuracy and still saves:** C scored 18/18 (better than no graph), −26% tokens, −11% cost, 7 turns instead of 10, ~20 s faster.
- Real money saves less than raw tokens because most tokens are cache reads (~1/10 the price).
- The wider the question (many files), the more the graph helps. For a question around one function, `rg` is already cheap.

### Limits

3 runs per arm and 2 tasks: enough to see the direction, not to pin exact numbers. The graph covers `src/` only, so questions about
framework code inside `node_modules/` get no help. Total cost of the benchmark: ~4.6 USD for 15 sessions.

## 2. rtk — command output compression (2026-12-11)

[rtk](https://github.com/rtk-ai/rtk) rewrites shell commands through a hook and trims their output before Claude reads it.
Output of `rtk gain` on the author's machine after ~2 months of daily work:

```text
Total commands:    16113
Input tokens:      60.6M
Output tokens:     10.4M
Tokens saved:      50.3M (82.9%)

  #  Command                   Count   Saved    Avg%
 1.  rtk grep                   2141   42.1M   15.1%
 2.  rtk read                   1224    3.6M   14.1%
 3.  rtk jest run                 78    2.3M   97.9%
 4.  rtk git diff -U0 ...          1  240.3K   49.8%
 5.  ps aux                        6  139.0K   97.3%
 6.  rtk tsc -p tsconfig...        1  137.3K  100.0%
 7.  rtk git branch -a            39   93.8K   60.3%
```

The biggest wins are test runners and compilers (97–100%: only failures are kept) and large greps.
Run `rtk gain` on your own machine to see your numbers.

## 3. Weekly limit — 63% of Claude Pro after a full work week (2026-12-11)

![Claude usage panel: Session 61%, Weekly 63%, resets Sat Dec 12](../assets/weekly-usage.png)

Claude's own usage panel, captured one day before the weekly reset. The week covered full-time work with **Claude Opus 5.5
(effort medium to high)** on a multi-repo project (a backend + several frontends): `/task` tickets end-to-end, local services
started by Claude, real-browser UI tests, reviews — plus building this toolkit itself.

Not a controlled benchmark — one person's week. Your usage depends on the project and how much Claude reads.
