# AGENTS.md — {{project_title}}

Cross-agent entry point for Codex and Antigravity. Read `.ai/project-rules.md` first — it is the
single source of truth for rules, stack, task routing, and commands.

Optional global tools (when installed locally; never replace repo rules):
- `init-cbmignore` — local `.cbmignore` + `.git/info/exclude` (never edit `.gitignore`)
- `rg` / `fd` / `ast-grep` / `codebase-memory-mcp` / `context-mode` / `rtk` — narrow lookup & quiet output
- `extract-design --repo . --write` · `flutter-ui-lint lib/` · `/design-studio` · `/ui-audit`
- `/handoff` · `/resume` — cross-agent continuation between Antigravity, Codex, and Claude Code
