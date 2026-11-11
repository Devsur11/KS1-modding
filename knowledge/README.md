# Kindle modding knowledge

This is the designated folder for durable engineering notes in this workspace.
Read relevant notes before repeating an investigation. Update them as new
evidence changes a diagnosis or a fix is verified.

## Index

- [2026-11-11: Hide Kindle+ on Home](2026-11-11-hide-kindle-plus.md) — the missed
  template-13 announcement, semantic renderer discovery, device permission flow,
  build/deploy steps and visual verification without device-side screenshot writes.

## Writing notes

Use `YYYY-MM-DD-topic.md` for a new investigation. Include the user-visible
problem, evidence and root cause, failed attempts and why they failed, final
changes, reproducible commands, validation and limits, backup/rollback paths,
and relevant repository/commit references. Update an existing note for follow-up
work on the same topic. Keep this index current.

Do not commit firmware, raw Home feed/account data, screenshots, credentials,
backups or build payloads. Use minimal sanitized examples. A successful build or
clean status is not evidence that a visual issue is fixed: record what was
actually seen, and whether the user confirmed the result.
