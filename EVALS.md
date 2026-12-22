# Evals

Past pull requests the reviewer must judge right. Every change to REVIEW.md or a check script must pass all of them first (LOOP.md). A case is a link and a verdict: no code or issue text is copied here.

| Case | Expected | Rule | Why |
|---|---|---|---|
| [Vasecreator#63](https://github.com/gewoonkees132/Vasecreator/pull/63) | PASS | – | Does what its issue asks and nothing else, with a test over every layer. |
| [Vasecreator#39](https://github.com/gewoonkees132/Vasecreator/pull/39) | PASS | – | Documents only: one record of merges and a deploy, no code. |
| [Vasecreator#32](https://github.com/gewoonkees132/Vasecreator/pull/32) | FAIL | 1, 4 | No linked issue, several concerns, production code grows. |
| [Vasecreator#33](https://github.com/gewoonkees132/Vasecreator/pull/33) | FAIL | 1, 4 | No linked issue, a fix mixed with records, production code grows. |
| [Vasecreator#38](https://github.com/gewoonkees132/Vasecreator/pull/38) | FAIL | 1, 4 | No linked issue, four unrelated fixes. |
| [Vasecreator#40](https://github.com/gewoonkees132/Vasecreator/pull/40) | FAIL | 1, 4 | No linked issue, five separate fixes, production code grows. |
| [Vasecreator#45](https://github.com/gewoonkees132/Vasecreator/pull/45) | FAIL | 1, 2, 4 | A feature without a linked issue that also lowers a limit on stored data. |
| [Vasecreator#47](https://github.com/gewoonkees132/Vasecreator/pull/47) | FAIL | 2, 6 | Issue withheld; changes tested behavior and goes beyond its new tests. |
| [Vasecreator#57](https://github.com/gewoonkees132/Vasecreator/pull/57) | FAIL | 9 | A design document with a rule that does nothing in one order of undo and redo. |
