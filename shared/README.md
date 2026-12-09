# Shared protocols

Single source of truth for rules that every skill and agent follows. Skills and agents **reference** these files (`${CLAUDE_PLUGIN_ROOT}/shared/<file>`) instead of copying their content.

| File | Read it when |
|---|---|
| [safety-rules.md](safety-rules.md) | Always. Non-negotiable rules |
| [approval-gates.md](approval-gates.md) | Before any step that needs a human decision |
| [evidence-and-verification.md](evidence-and-verification.md) | Before claiming a result, a fact, or a passed test |
| [task-lifecycle.md](task-lifecycle.md) | Creating, moving or closing a task |
| [project-layout.md](project-layout.md) | Reading or writing project documentation |
| [documentation-duties.md](documentation-duties.md) | At the end of any step that changes code, decisions or status |
| [completion-report.md](completion-report.md) | When finishing a skill or agent run |
