---
description: Trace execution paths, data flow, and root causes without changing code.
argument-hint: "<flow, behavior, or bug to trace>"
---
Trace: $ARGUMENTS

1. Read the code along the full path from entry point to exit, including callers and config or registration code, and read relevant tests when verifying expected behavior.
2. Trace the call chain, data changes, and state updates step by step, citing exact files and functions (or line numbers).
3. If you are tracing a bug or unexpected behavior, follow the symptom back to where the bad data or wrong assumption originates, and point out any similar code paths with the same problem.
4. Separate what the code proves from what depends on runtime inputs or state. If part of the path remains uncertain, state the exact check or reproduction step needed to confirm it.
5. Keep the trace read-only.
