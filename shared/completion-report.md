# Completion report format

Every skill and agent ends its run with this report (Markdown), in chat. Keep it short. Link to files instead of repeating their content.

```markdown
## <Skill or agent> — completion report
**Outcome:** COMPLETED | PARTIAL | BLOCKED | NEEDS APPROVAL (<gate>)
**Scope:** <what was asked>

### Done
- <change> — <file link>

### Verification
| Check | Command / method | Result |
|---|---|---|
| Unit tests | `npm test` | PASSED (128/128) |
| iOS build | `xcodebuild … build` | NOT RUN — Xcode not available |

### Documentation updated
- tracking/CURRENT-FOCUS.md, …

### Open items
- <problem / risk / blocker with ID>

### Next step
- <one concrete action, or the approval being requested>
```

Rules:
- Results follow [evidence-and-verification.md](evidence-and-verification.md). `NOT RUN` is acceptable. A guessed `PASSED` is not.
- `COMPLETED` only when every validation criterion of the skill is met.
- If a gate is pending, the outcome is `NEEDS APPROVAL` and the report ends with the exact question.
- If a rule in the project's `.claude/rules/project.md` changed what was done (an extra check, a stricter limit), name it under "Done" or "Verification". If one was ignored because it would weaken a gate, safety rule or evidence requirement, say so under "Open items".
