---
description: Plan concrete code changes from the current task or discussion, get confirmation, and then implement them.
argument-hint: "[optional scope or instructions]"
---
Implement: $ARGUMENTS

1. Load the `coding` skill. Read the target files, entry points, and callers before planning.
2. Write a brief change plan. List the specific files and symbols to add, change, or remove (including old paths to delete), and explain how the change fits the existing code. Separately call out any non-obvious choices or defaults, along with any open questions, conflicts, or simpler options found in the code. Wait for me to confirm before editing any files.
3. After I confirm, implement the changes following the `coding` skill. Put my actual goal and code preferences ahead of finishing the plan at all costs. If writing the code exposes a gap or edge case that would require extra complexity, awkward workarounds, or wider scope, stop and point it out.
4. Briefly report what changed and why.
