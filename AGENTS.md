# Instructions for coding agents

## Project context
- Read `README.md`, `PROMPT2.md`, and `testings/README.md` before changing
  the installer or its test workflow.
- Keep `install-pi-local.sh`, `PROMPT2.md`, and `README.md` consistent when
  installation behavior changes.
- Preserve existing Pi settings, skills, and shell startup content; inspect the
  script before altering installation behavior.
- Keep persistent PATH setup idempotent and aligned with the documented Bash,
  Zsh, Fish, and POSIX shell startup-file matrix.
- Keep the quick-install command in `README.md` as the direct GitHub raw
  `curl | bash` command.

## Safety and validation
- Do not run `install-pi-local.sh` on the host unless the current user
  explicitly authorizes it. Prefer the disposable Ubuntu Docker procedure in
  `testings/README.md`.
- After editing shell code, run `bash -n install-pi-local.sh` and
  `git diff --check`.
- Distinguish the local-checkout Docker test from the GitHub raw URL test.
  Raw GitHub serves only committed and pushed files.
- To test changed code via raw GitHub, push it on a temporary branch and test
  that branch's raw URL in Docker. Delete the branch locally and remotely
  afterward. Never push test-only commits to `master` or rewrite its history.
- Do not commit or push changes unless the user asks.
- Report which test path was run and whether changes remain uncommitted.
