# Changelog

Newest first. Each week the loop adds a scoreboard line, then what it changed and why.

Scoreboard format, per week and summed over the repositories, except size:

`<week> · merged N · reverted N · brake trips N · review fails N · skipped nights N · size <repo> N/<ceiling>, … · violations N · issues closed N · kit N characters, N rules`

## 2026-12-10
- First version: the night procedure, the maintainer check (fence, size, brake, review, audit) with its tests, the setup template and the weekly loop.
- Set up on the first repository, Ifc_Sql_Mcp. SETUP.md step 4 now adds an Actions policy: GitHub blocks `pull_request_target` in public repositories without one, so the check never started. Steps 5.2 and 5.3 now say when a re-run is enough: it reads the variables anew, but keeps the default branch as it was.
