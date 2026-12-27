# Changelog

Newest first. Each week the loop adds a scoreboard line, then what it changed and why.

Scoreboard format, per week and summed over the repositories, except size:

`<week> · merged N · reverted N · brake trips N · review fails N · skipped nights N · size <repo> N/<ceiling>, … · violations N · issues closed N · kit N characters, N rules`

Merged, reverted and review fails count pull requests made through an app; issues closed, the maintainers' issues a night closed; rules, the numbered rules of REVIEW.md plus the Practice lines of NIGHT.md.

## 2026-12-27
`2026-12-20 to 2026-12-27 · merged 18 · reverted 0 · brake trips 0 · review fails 7 · skipped nights 0 · size Vasecreator 22441/23500 · violations 0 · issues closed 0 · kit 8523 characters, 12 rules`

The first weekly run. It covers Vasecreator, where the check has run since 2026-12-22 and the nights since 2026-12-23.
- Nights made 14 of the 18 merges, all clean-ups: 818 production lines less. The other four, Vasecreator#62 to #65, closed an issue each. The audit of 30 days found nothing and `main` stayed green.
- The review gate failed five times on a finding (Vasecreator#72 three times, #97, #98) and twice on time (#72), before a review got 40 minutes.
- No night closed a maintainer's issue: Vasecreator#59 waits for an answer, and #76 was passed over.

Changed: NIGHT.md gets its first three Practice lines.
- Try many random inputs and orders before opening a fix, and compare with the default branch. Vasecreator#72 and #77 failed on cases they hadn't tried, and both lost something the default branch gets right (rule 2).
- Search the documents for a changed name, and check a claim about every case. Vasecreator#97 and #98 failed rule 9 on a document that didn't match the code; one more commit fixed each.
- Before maintenance, give every open maintainer's issue a whole pull request or a question. Four nights in a row passed over Vasecreator#76 without asking anything there, and five heartbeats listed it as waiting for the owner. "Whole", because the check refuses a part of an issue (QUEUE.md).

Kept: what landed by hand on 22 and 23 December and Vasecreator now uses (`KIT_JUDGE` is at c430830). That is two fresh reviews per pull request, a clearer rule 9, 40 minutes for a review, rule 4 for changes without code, Opus 5.6 and nine eval cases. No revert or red `main` followed. Nothing to prune.

## 2026-12-10
- First version: the night procedure, the maintainer check (fence, size, brake, review, audit) with its tests, the setup template and the weekly loop.
- Set up on the first repository, Ifc_Sql_Mcp. SETUP.md step 4 now adds an Actions policy: GitHub blocks `pull_request_target` in public repositories without one, so the check never started. Steps 5.2 and 5.3 now say when a re-run is enough: it reads the variables anew, but keeps the default branch as it was.
