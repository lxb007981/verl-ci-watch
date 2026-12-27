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
- **Verdict:** `VERL_BUG`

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

## Follow-ups for the human (not addressed)

- **Weigh verl's contribution policy before opening:** this is a one-line change. Unlike a cleanup, it unblocks a nightly
  job that cannot start on `main`, so it is not busywork under that rule; the reviewer decides.
- `examples/grpo_trainer/run_qwen3_30b_veomni.sh:26` exports `VLLM_VERSION=0.23.0` on its `npu` branch, and the Ascend
  tutorial links it as the recipe for this model and engine. It takes the same import on the 0.34.0 image. No workflow runs
  it and I could not check it against older images, so it is not in this branch. The same deletion is the likely fix.
- The job has no checking-script step. Its script has run under `set -xo pipefail` since #9169 (`4bf88526`, merged 2026-12-14), so
  its exit code follows the trainer's (corrected 2026-12-27: this record and the PR body said the opposite until then). A green
  conclusion means the trainer exited 0; the log should still show `Training Progress: 100%|██████████| 15/15`.
