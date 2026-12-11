# Instructions for coding assistants

Before doing any work in this repository:

1. Read `PROJECT_STATUS.md` in full, especially the newest **CURRENT HANDOVER** section.
2. Check the current `main` branch and fetch the latest version of every file you intend to edit. Do not rely on stale conversation snippets or overwrite newer changes.
3. Follow the user's scope strictly: implement only explicitly requested changes. Do not add features, refactor, redesign UI, or modify unrelated behavior without permission.
4. Do not build an APK or trigger a build workflow unless the user explicitly asks for an APK build.
5. Preserve existing working behavior. If an unrelated issue is noticed, report it instead of fixing it.
6. After each completed code change, update `PROJECT_STATUS.md` with the date, exact files changed, concise change summary, commit SHA, what was and was not tested, and the next pending task. Keep historical notes; append a dated current handover rather than silently erasing history.
7. Never claim a build or device test succeeded unless verified. CI success is not proof of physical-device testing.
8. Never commit keystores, passwords, tokens, or GitHub Actions secrets.

For a new conversation, the user may simply say: "Đọc AGENTS.md và PROJECT_STATUS.md rồi tiếp tục Asset Editor." Read both files before proceeding.
