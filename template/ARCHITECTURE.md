# Architecture

The maintainer check's reviewer reads this on every pull request. Keep it under 2,000 characters and true. Protected by the fence: only the owner changes it.

## Modules
<!-- One line per top-level module: what it owns and what it may import. Example: -->
- `src/core`: the domain logic; imports nothing else in `src`.
- `src/api`: HTTP handlers; may import `core`.

## Rules
<!-- Few and checkable; name the tool that enforces each. Examples: -->
- Imports point inward: `api` may import `core`, never the reverse. Enforced by `<tool>`.
- No import cycles. Enforced by `<tool>`.
- No function above complexity 10. Enforced by `<tool>`.
- Today's violations are listed in `<baseline file>`; the list only shrinks.

## Decisions
<!-- Choices the code is held to, each with a one-line reason. -->
