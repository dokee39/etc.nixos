---
description: Review code changes or files for bugs, security issues, performance problems, and design quality.
argument-hint: "<files, diff, or PR URL>"
---
Review: $ARGUMENTS

1. Load the `coding` skill. Read the full affected files or functions, along with relevant callers, entry points, and tests.
2. Judge defects against the project's actual usage and trust boundary. Check for logic bugs, broken assumptions, state or concurrency issues, unhandled external failures, boundary security flaws or exposed secrets, and real performance or resource problems.
3. Check the code against the `coding` skill for bypassed existing helpers, leftover parallel paths from partial migrations, outdated names, unneeded abstractions, redundant defensive code, and weak or over-mocked tests. Do not ask for redundant internal checks, extra layers, or cold-path micro-optimizations.
4. If tests or the build fail, account for those failures.
5. Report concrete findings ordered `Fix`, `Quick fix`, then `Tradeoff`, formatted as `[Fix|Quick fix|Tradeoff] file:line — issue and impact` (note trigger assumptions and fix cost when they affect the call). Omit extreme edge cases clearly not worth the complexity:
   - `Fix`: real issues under actual usage.
   - `Quick fix`: minor issues with trivial, low-risk fixes.
   - `Tradeoff`: plausible issues whose fix adds noticeable complexity or depends on unconfirmed usage assumptions; weigh before changing.
   If there are no real issues, say so plainly.
6. Keep the review read-only.
