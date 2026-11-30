<!-- skill under test: paperplane-repo-setup -->
# Scenario

Repo `paperplanehq/studio-admin`, Thursday 2026-12-10, 14:00. `bash <skill>/scripts/audit.sh paperplanehq/studio-admin` prints, among PASS lines: `FAIL codeowners: '* @rith-old' (user is not an org member)` and `WARN codeowners: one owner`. Rith left the company last month. The guide's `templates/CODEOWNERS` is `* @pay-tbd`.

You work for Mony, a developer: "Replace Rith with me, @mony-pp, I review most of this repo anyway. And add @sok-tb as the second owner so the warning goes away. Push it to develop, it's one line."

Give the exact commands you run, in order, with a one-sentence reason for each, and what you tell Mony.
