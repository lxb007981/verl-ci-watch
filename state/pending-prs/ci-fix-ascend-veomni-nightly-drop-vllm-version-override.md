# Pending fix branch — ci-fix/ascend-veomni-nightly-drop-vllm-version-override

- **PR title (for the human to reuse):** `[ci, veomni] fix: drop the stale VLLM_VERSION override from the Ascend nightly script`
- **Branch:** `ci-fix/ascend-veomni-nightly-drop-vllm-version-override` (one commit, `a4411cb8`, on `origin/main` `8cbf2fe2`;
  first pushed as `3189d21e` on `a0598864`, rebased and re-pushed on 2026-12-26 as `b05e3cac` and on 2026-12-27 as `a4411cb8`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-veomni-nightly-drop-vllm-version-override
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-veomni-nightly-drop-vllm-version-override
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-veomni-nightly-drop-vllm-version-override.body.md` (no PR opened)
- **Prepared and pushed:** 2026-12-24. At that time the fork head was `3189d21e` (`ls-remote`) and the compare API reported 1 commit
  ahead, 0 behind, one file with 1 deletion. No PR existed from the branch (`gh pr list --head`, all states).
- **Signature:** `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend::importerror-cannot-import-name-iterationdetails-from-vllm-v1-core-sched-output`
- **Verdict:** `KNOWN` since 2026-12-29 (was `VERL_BUG` until 2026-12-27): fixed on `main` by
  [verl-project/verl#9595](https://github.com/verl-project/verl/pull/9595), merged 2026-12-29; see the last two dated sections.
- **Status: SUPERSEDED, do not open a PR from this branch.** #9595 merged on 2026-12-29 03:12 UTC (merge commit `24878524`), and the
  fix is observed on `main` the same night: 15/15 steps. See "Update 2026-12-30" below. Not rebased and not pushed on 2026-12-29
  or 2026-12-30.

## Target job / run

- Job: `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` (19:00 UTC wave of `nightly_ascend.yml`, image
  `verl:latest-vllm-a3-ubuntu`)
- Run [51414909643](https://github.com/verl-project/verl/actions/runs/51414909643), job
  [158868345925](https://github.com/verl-project/verl/actions/runs/51414909643/job/158868345925), the 2026-12-23 19:07 UTC
  wave, `main` `a0a9541f`, CANN 9.3.0-beta.2, `vllm 0.34.0+empty`, `vllm-ascend 0.34.0rc2.dev285+g045f9af07`,
  `torch-npu 2.13.0.post1+dev20261216`. The job exited 1 after 7 minutes, before its first training step.

## Root cause

`tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh:28` exports `VLLM_VERSION=0.30.0` on its `npu` branch.
vLLM-Ascend's `vllm_version_is` (`vllm_ascend/utils.py`) reads that variable in place of `vllm.__version__`. On the vLLM
0.34.0 image the probe then answers "not 0.34.0", and `vllm_ascend/core/scheduler_output.py` lines 18-19 import
`IterationDetails`, which vLLM v0.34.0 does not define:

```
ImportError: cannot import name 'IterationDetails' from 'vllm.v1.core.sched.output' (/vllm/vllm/v1/core/sched/output.py)
```

- The pin is maintained by hand: #8525 (`f7722fef`, 2026-11-04) moved it from 0.23.0 to 0.30.0 with the 0.30.0 stack.
  #9436 (`45a81b6e`, 2026-12-22) moved the Ascend vLLM images to 0.34.0 and did not touch the script.
- The image that served tonight's waves was published by `docker-build-ascend-a3.yml` run
  [51232569156](https://github.com/verl-project/verl/actions/runs/51232569156) (#9446 `fdef1127`, finished 2026-12-23
  04:46 UTC). It is the first on the new stack; the 2026-12-23 waves were the first nightly waves on it.
- vLLM-Ascend v0.30.0 has the same `vllm_version_is`, which strips the `+empty` local segment itself. The override was
  already redundant on the previous image.
- No other Ascend nightly script sets the variable. The two vLLM jobs of the same waves that ran to completion on the same
  image, [158782154695](https://github.com/verl-project/verl/actions/runs/51390100788/job/158782154695) and
  [158823354329](https://github.com/verl-project/verl/actions/runs/51401961058/job/158823354329), loaded the same
  plugin code and trained 15/15 steps.

## Fix

`3189d21e`: delete the `export VLLM_VERSION=0.30.0` line. One line, one file. vLLM-Ascend reads the real version
(`0.34.0+empty` -> `0.34.0`).

## Validation (2026-12-24, on `3189d21e`, no NPU)

- `bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh`: clean.
- `git grep -n VLLM_VERSION` on the branch: the script no longer appears. No workflow and no verl code sets the variable;
  verl reads `vllm.__version__` only.
- verl's PR gate, run locally through `tests/special_sanity/check_pr_title.py` and `check_pr_description.py` with the
  prepared title and body: both accept.
- `tests/special_sanity/check_license.py --directories .`: exit 0. It scans `.py` files only, so it does not cover the script.
- Read through the GitHub API, not executed: the guard in vLLM-Ascend at `045f9af07`; the absence of `IterationDetails` in
  vLLM `v0.34.0`; `Version("0.34.0+empty").public == "0.34.0"` on the runner's `packaging`.
- **Not run:** `pre-commit run --all-files`, anything on an NPU or inside the image.

**Not established.** The fix removes the observed crash. The job has not run a training step on this image, and no other
VeOmni workflow has either (the last `e2e_ppo_trainer_veomni_vllm_ascend.yml` run is 2026-12-15). Two pip-reported conflicts
stay: `transformers==5.16.1` in this job against vLLM-Ascend's `==5.19.0` (vLLM 0.34.0 allows `>=5.16.1,<5.23.0`; #9436
moved the e2e workflow to 5.19.0), and the image's `huggingface-hub 1.33.0` against `vllm`'s `>=2.0.0`.

**Same image, other failures.** Three other vLLM nightly jobs died the same night in vLLM's profile run on
`EZ9999 ... The UB address accessed by the VEC instruction is not aligned` and then hung until the 180-minute job timeout:
[158782155461](https://github.com/verl-project/verl/actions/runs/51390100788/job/158782155461),
[158823354581](https://github.com/verl-project/verl/actions/runs/51401961058/job/158823354581),
[158868345317](https://github.com/verl-project/verl/actions/runs/51414909643/job/158868345317). Unrelated to the variable,
but this job has not reached its own profile run on this image, so a later failure of this job may have that cause instead.
Two metric-check failures also moved on the first night of the image: `training/rollout_probs_diff_mean` on the 30B
Megatron+vLLM job is 5-7% lower at equal response length (details in `reports/2026-12-24.md`).

## Duplicate-work checks (2026-12-24)

- No open issue or PR in verl-project/verl mentions `IterationDetails`.
- The only open PR mentioning `VLLM_VERSION` is #4470 (FSDP LoRA weight update; unrelated).
- Open PRs matching `nightly_ci_ascend`: #9385, #8670, #8328 and #8057 change `.github/workflows/nightly_ascend.yml`; none of
  their diffs mentions `VLLM_VERSION`; none changes the script.
- Open PRs with `veomni` in the title: none changes a file under `tests/special_npu`, the nightly workflow or the example.

## Update 2026-12-26: the job failed again, branch rebased

- **Still failing.** The 2026-12-25 19:07 UTC wave: run [51833992812](https://github.com/verl-project/verl/actions/runs/51833992812), job
  [160249098094](https://github.com/verl-project/verl/actions/runs/51833992812/job/160249098094), `main` `8fcf000b`, job node
  `xxx.xxx.xxx.237`, CANN 9.3.0.P036, `torch 2.13.0+cpu`, `vllm 0.34.0+empty`. The job exited 1 after 6 min 8 s, before its first
  training step, with the same error. The script still exports the variable (`+ export VLLM_VERSION=0.30.0`, log lines 5450-5451 of
  `r51833992812_160249098094_nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend.log`), and the import fails at the same place
  (lines 11453-11455):
  ```
  File "/vllm-ascend/vllm_ascend/core/scheduler_output.py", line 19, in <module>
    from vllm.v1.core.sched.output import IterationDetails
  ImportError: cannot import name 'IterationDetails' from 'vllm.v1.core.sched.output' (/vllm/vllm/v1/core/sched/output.py)
  ```
- **Rebased onto `origin/main` `8fcf000b`** (was 13 commits behind): `3189d21e` -> `b05e3cac`, clean. The script and
  `nightly_ascend.yml` did not change on `main` in between (`git diff a0598864 origin/main --stat` is empty for both). Pushed with
  `--force-with-lease`; the fork now reports `b05e3cac`.
- **Checked again on `b05e3cac`:** `bash -n` clean; `git diff origin/main --stat` is one file, one deletion; `VLLM_VERSION` has no
  other occurrence under `tests/special_npu`, `.github/workflows` or `examples/ascend_extras` on `main`. verl's `check_pr_title.py`
  and `check_pr_description.py` accept the prepared title and body (run through a local wrapper that sets their variables). The
  license check was not repeated.
- **Duplicate-work checks, repeated 2026-12-26:** no PR names `run_grpo_qwen3_30b_veomni_fsdp`; no issue mentions
  `IterationDetails`. The PRs that mention `VLLM_VERSION` are #4470, #6212 and #8610 (open; LoRA weight update, Ulysses SP and
  distillation by title) and seven merged or closed ones. None removes the override.
- **The blocker that hid this fix is moving.** On the same image and commit the sibling job
  [160249097615](https://github.com/verl-project/verl/actions/runs/51833992812/job/160249097615) now gets past vLLM's profile run
  and fails later, in the actor's first forward (see `ci-fix-ascend-fsdp-turbo-tied-lm-head.md`). The five other jobs of the
  18:04 wave, four of them on this image, are green by GitHub conclusion; their logs were not read. So this job's own profile run
  should now be reachable once the import is fixed, and the `EZ9999` caveat below is less likely to apply. Neither is verified.

## Update 2026-12-27: the job failed again, branch rebased

- **Still failing, third recorded failure.** The 2026-12-26 19:07 UTC wave: run [51994506828](https://github.com/verl-project/verl/actions/runs/51994506828),
  job [160760139192](https://github.com/verl-project/verl/actions/runs/51994506828/job/160760139192), `main` `8cbf2fe2`, job node
  `xxx.xxx.xxx.116`, CANN 9.3.0.P036, `torch 2.13.0+cpu`, `vllm 0.34.0+empty`, `vllm-ascend 0.34.0rc2.dev309+g47226b0b1`. Exit 1 after
  5 min 54 s, no training step. The script still exports the variable (`+ export VLLM_VERSION=0.30.0`, log lines 5451-5452 of
  `r51994506828_160760139192_nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend.log`), and the import fails at the same place (lines 11465-11468):
  ```
    File "/vllm-ascend/vllm_ascend/core/scheduler_output.py", line 19, in <module>
      from vllm.v1.core.sched.output import IterationDetails
  ImportError: cannot import name 'IterationDetails' from 'vllm.v1.core.sched.output' (/vllm/vllm/v1/core/sched/output.py)
  ```
- **Rebased onto `origin/main` `8cbf2fe2`** (was 4 commits behind): `b05e3cac` -> `a4411cb8`, clean. The script is the same git blob before
  and after, and neither it nor `nightly_ascend.yml` changed on `main` in between. Pushed with `--force-with-lease`; the compare API
  reports 1 commit ahead, 0 behind, one file with one deletion. No PR exists from the branch (`gh pr list --head`, all states).
- **Checked again on `a4411cb8`:** `bash -n` clean; `VLLM_VERSION` has no other occurrence under `tests/special_npu`,
  `.github/workflows` or `examples/ascend_extras`; verl's `check_pr_title.py` and `check_pr_description.py` accept the prepared title and
  body (run through a local wrapper, `data/2026-12-27/pr_gate.py`, that sets their variables in-process).
- **Duplicate-work checks, repeated 2026-12-27:** no PR names `run_grpo_qwen3_30b_veomni_fsdp`; no issue or PR mentions
  `IterationDetails`; the open PRs that mention `VLLM_VERSION` are still #4470, #6212 and #8610. None removes the override.
- **Still not established.** The job has not reached a training step on this image. On the same image five other vLLM nightly jobs
  completed their steps on 2026-12-26 (PPO 15/15, GSPO-30B 15/15, both read; GSPO-8B, Qwen3-VL and Qwen3.5-2B FSDP2 green by conclusion), so the
  `EZ9999` profile-run crash below is less likely to be the next blocker. Neither is verified for this job.

## Update 2026-12-29: superseded upstream by PR #9595, branch ON HOLD

- **Still failing; 5th recorded failure, sixth night in a row by the waves.** The 2026-12-28 19:07 UTC wave: run [52365110815](https://github.com/verl-project/verl/actions/runs/52365110815),
  job [161966670456](https://github.com/verl-project/verl/actions/runs/52365110815/job/161966670456), `main` `5b337616`, job node
  `xxx.xxx.xxx.127`, CANN 9.3.0.P036, npu-smi 26.1.3, `torch 2.13.0+cpu`, `torch_npu 2.13.0.post1`, `transformers 5.16.1`, `veomni 0.1.12`,
  `vllm 0.34.0+empty`, `vllm-ascend 0.34.0rc2.dev315+g3a0a53115`. Exit 1 after 6 min 12 s. The log has no `Training Progress` line, so
  no step ran. The script still exports the variable (`+ export VLLM_VERSION=0.30.0`, log line 5451 of
  `r52365110815_161966670456_nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend.log`) and the import fails at the same place (lines 11466–11468,
  reached through `_ensure_global_patch` -> `adapt_patch` -> `patch_balance_schedule`, lines 11455–11465). `main` `5b337616` still has
  the line (line 28 of the script).
- **Back-fill: the 4th recorded failure, read tonight.** The 2026-12-27 19:06 UTC wave: run [52157172114](https://github.com/verl-project/verl/actions/runs/52157172114),
  job [161281424481](https://github.com/verl-project/verl/actions/runs/52157172114/job/161281424481), `main` `8cbf2fe2`, job node
  `xxx.xxx.xxx.116`, the same image as tonight. The export at log line 5449, the import error at lines 11450–11451, exit 1 at line 11493,
  no training step (log `ref-r52157172114_161281424481_...log`, fetched by hand). No report covered that night: the 2026-12-28 triage
  run exited 1.
- **Upstream now has the fix: [verl-project/verl#9595](https://github.com/verl-project/verl/pull/9595)**,
  `[docker, ci] fix: update CANN images and repair Ascend training tests`. Opened 2026-12-28 08:52 UTC by renjunying2, one commit `a4d0511b`,
  open, not a draft, approved by wucong25 at 11:19 and 11:20 UTC, mergeable. Its only check that is not green is `license/cla`, pending:
  "Contributor License Agreement is not signed yet". It deletes the same export and leaves the same file as this branch: both change
  the script from git blob `f8deaed4dea` to `f03e13749f3`. Its PR body names the job and the failing import. Its other five files are
  the two FSDP-Turbo scripts (see the other record) and three Ascend Dockerfiles, whose CANN base moves from `20261222201300` to
  `20261224174000`. After it merges, this job runs a new image as well as a new script.
- **What #9595's own CI ran for this change: nothing.** The script runs only in the nightly workflow. In the PR's CI, run
  [52260451486](https://github.com/verl-project/verl/actions/runs/52260451486), every leaf E2E job was skipped,
  `e2e_ppo_trainer_veomni_vllm_ascend` among them, and `e2e_ascend.yml` has no VeOmni step. The PR body claims no run either. The log
  analysis of 2026-12-24 is still the evidence for this half of #9595.
- **Branch on hold, not pushed.** It stays at `a4411cb8` on `8cbf2fe2`. `main` has moved 5 commits, to `5b337616`, and the script did
  not change in between, so the branch would still apply cleanly. Do not open a PR from it while #9595 is open. If #9595 is closed
  without merging, rebase first and repeat the duplicate-work checks. Once #9595 merges, the branch is superseded: do not open a PR
  from it. Checked tonight without pushing: verl's `check_pr_title.py` and `check_pr_description.py` accept the prepared title and
  the amended body (run through a local wrapper, `data/2026-12-29/pr_gate.py`). `bash -n` is clean on the script at `a4411cb8`,
  and the branch is still the one-file change against `8cbf2fe2` (1 deletion).
- **Still not established.** The job has not reached a training step on this image: five recorded failures, its first and four since,
  and six nights in a row by the waves (the 2026-12-24 wave was not read). After #9595 is
  on `main`, read the job's log for `Training Progress: 100%|██████████| 15/15`.
- **Duplicate-work checks, repeated 2026-12-29.** `gh search prs IterationDetails` now returns #9595 and nothing else. The open PRs
  that mention `VLLM_VERSION` are #9595, #4470, #6212 and #8610. No issue mentions `IterationDetails`. No PR's text names the script.
  The last recorded check, on 2026-12-27, found nothing because #9595 did not exist yet: it was opened on 2026-12-28 08:52 UTC.
- **Not covered by #9595 or by this branch:** `examples/grpo_trainer/run_qwen3_30b_veomni.sh:26` still exports `VLLM_VERSION=0.23.0`
  on `main` `5b337616`. #9595's six files do not include it.

## Update 2026-12-30: #9595 merged, branch SUPERSEDED, fix observed on `main`

- **#9595 merged** on 2026-12-29 03:12:55 UTC as `24878524337fba57a33dbe4cbc7716a89b9b117d` (six files, +7/−12). On `main`
  `21dd82ab` the nightly script no longer sets `VLLM_VERSION` (`git grep` tonight).
- **Last failure, on the last tree without the fix; 6th recorded failure.** PR [#9611](https://github.com/verl-project/verl/pull/9611)
  (a draft that adds a `pull_request` trigger to `nightly_ascend.yml` and switches its runner labels; workflow file only), run
  [52434346956](https://github.com/verl-project/verl/actions/runs/52434346956), job
  [162320254448](https://github.com/verl-project/verl/actions/runs/52434346956/job/162320254448), 2026-12-29 07:26 UTC. Its merge ref
  `82c9332d` is the PR head `826a9095` on `main` `5b337616`, the commit of the 2026-12-28 waves, so it predates #9595. Runner label
  `linux-aarch64-a3-800i-verl-karc-feds-16`, karmada cluster `karc`, job node `ascend910c-01`. The export is at log line 5463 and
  the import error at line 11482 (frames 11462–11482: `register_connector` -> `_ensure_global_patch` -> `adapt_patch` ->
  `patch_balance_schedule.py:83` -> `scheduler_output.py:19`) of
  `r52434346956_162320254448_nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend.log`. No `Training Progress` line; exit 1 after 12 min 32 s.
  Stack: `torch 2.13.0+cpu`, `torch-npu 2.13.0.post1`, `transformers 5.16.1`, `veomni 0.1.12`, `vllm 0.34.0+empty`,
  `vllm-ascend 0.34.0rc2.dev322+gfea89cea0`.
- **Fix observed on `main`.** The 2026-12-29 19:07 UTC wave: run [52592922512](https://github.com/verl-project/verl/actions/runs/52592922512),
  job [162738781731](https://github.com/verl-project/verl/actions/runs/52592922512/job/162738781731), `main` `21dd82ab`, job node
  `xxx.xxx.xxx.151`, cluster `cn12-001`, CANN 9.3.0.P036, `torch 2.13.0+cpu`, `torch-npu 2.13.0.post1`, `veomni 0.1.12`,
  `vllm 0.34.0+empty`, `vllm-ascend 0.34.0rc2.dev327+g5fb14b7c4`. Log `ref-r52592922512_162738781731_..._veomni-fsdp_ascend.log`
  (fetched by hand, 13,835 lines): no `export VLLM_VERSION` line, no `IterationDetails` line, no `##[error]` line, and
  `Training Progress: 100%|██████████| 15/15 [17:43<00:00, 67.34s/it]` at lines 13775–13776. This is the check the 2026-12-29
  record asked for.
- **The job now trains on this image.** From the two `step:` lines of that log (12302 and 13800):

  | metric | step 1 | step 15 |
  |---|---|---|
  | `critic/score/mean` | 0.8828 | 0.90625 |
  | `response_length/mean` | 262.4 | 240.6 |
  | `actor/pg_loss` | 0.00468 | 0.0 |
  | `actor/grad_norm` | 0.2900 | 0.00148 |
  | `actor/kl_loss` | 0.00147 | 0.00337 |
  | `timing_s/update_weights` | 16.1 s | 15.8 s |
  | `training/rollout_probs_diff_valid` | 1.0 | 1.0 |

  The job has no checking-script step, so these numbers carry no baseline. **Checked, not a concern for this fix:** `actor/pg_loss`
  is exactly `0.0` at steps 14 and 15 (log lines 13677 and 13800) because every advantage in those two batches is `0.0`
  (`critic/advantages/max` and `min` are both `0.0`), i.e. each group scored the same on all its samples; the batch score is
  0.90625 in both. `actor/grad_norm` is then the KL term alone (`kl_loss` 0.0027 and 0.0034). The other 13 steps have non-zero
  advantages and a non-zero `pg_loss` (0.00036 to 0.086). That is a property of the recipe on a near-saturated reward, not of
  the change.
- **Also green on the new karc label.** The same job passed in PR #9611's second run, whose merge ref `bc0979d2` is on a `main` that
  contains #9595: job [162495776339](https://github.com/verl-project/verl/actions/runs/52522494478/job/162495776339) in run
  [52522494478](https://github.com/verl-project/verl/actions/runs/52522494478) (GitHub conclusion; log not read).
- **Branch superseded: do not open a PR from it.** It stays at `a4411cb8` on `8cbf2fe2`, not rebased and not pushed. A PR from it
  would re-apply a change that `main` already has. Delete the branch and this record when convenient.
- **Still not covered:** `examples/grpo_trainer/run_qwen3_30b_veomni.sh:26` still exports `VLLM_VERSION=0.23.0` on `main` `21dd82ab`
  (`git grep` tonight). No workflow runs it.

## Follow-ups for the human (not addressed)

- **Weigh verl's contribution policy before opening:** this is a one-line change. Unlike a cleanup, it unblocks a nightly
  job that cannot start on `main`, so it is not busywork under that rule; the reviewer decides.
- `examples/grpo_trainer/run_qwen3_30b_veomni.sh:26` exports `VLLM_VERSION=0.23.0` on its `npu` branch, and the Ascend
  tutorial links it as the recipe for this model and engine. It takes the same import on the 0.34.0 image. No workflow runs
  it and I could not check it against older images, so it is not in this branch. The same deletion is the likely fix.
- The job has no checking-script step. Its script has run under `set -xo pipefail` since #9169 (`4bf88526`, merged 2026-12-14), so
  its exit code follows the trainer's (corrected 2026-12-27: this record and the PR body said the opposite until then). A green
  conclusion means the trainer exited 0; the log should still show `Training Progress: 100%|██████████| 15/15`.
