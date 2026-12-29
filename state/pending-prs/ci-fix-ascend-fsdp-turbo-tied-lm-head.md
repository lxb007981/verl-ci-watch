# Pending fix branch — ci-fix/ascend-fsdp-turbo-tied-lm-head

- **PR title (for the human to reuse):** `[ci, fsdp] fix: keep tied embed_tokens and lm_head in one FSDP unit in the Qwen3.5-2B FSDP-Turbo nightly`
- **Branch:** `ci-fix/ascend-fsdp-turbo-tied-lm-head` (one commit, `a1744596`, on `origin/main` `8cbf2fe2`; first pushed as `fc0cf506` on
  `8fcf000b` on 2026-12-26; found at `16a454fe` on `3e5ad2c1` on 2026-12-27, moved outside the triage; rebased by the triage to
  `a1744596` on 2026-12-27)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-fsdp-turbo-tied-lm-head
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-fsdp-turbo-tied-lm-head
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-fsdp-turbo-tied-lm-head.body.md` (no PR opened)
- **Prepared and pushed:** 2026-12-26. One file, 5 insertions, 3 deletions.
- **Signature:** `nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend::valueerror-parameter-lm-head-weight-shared-with-a-parameter-already-managed-by-another-fsdp-group`
- **Verdict:** `KNOWN` since 2026-12-29 (was `VERL_BUG` until 2026-12-27): fixed on `main` by
  [verl-project/verl#9595](https://github.com/verl-project/verl/pull/9595), merged 2026-12-29; see the last two sections.
- **Status: SUPERSEDED, do not open a PR from this branch.** #9595 merged on 2026-12-29 03:12 UTC (merge commit `24878524`), and the
  fix is observed on `main` the same night: 5/5 steps. See "Update 2026-12-30" at the end. Not rebased and not pushed on 2026-12-29
  or 2026-12-30.

## Target jobs / runs

- Job [161966669864](https://github.com/verl-project/verl/actions/runs/52365110815/job/161966669864), run
  [52365110815](https://github.com/verl-project/verl/actions/runs/52365110815): the 2026-12-28 19:07 UTC wave, `main` `5b337616`, job node
  `xxx.xxx.xxx.163`, CANN 9.3.0.P036, npu-smi 26.1.3, `torch 2.13.0+cpu`, `torch_npu 2.13.0.post1`, `vllm 0.34.0+empty`,
  `vllm_ascend 0.34.0rc2.dev315+g3a0a53115`. Exit 1 after 10 min 58 s; no training step.
- Job [161281424054](https://github.com/verl-project/verl/actions/runs/52157172114/job/161281424054), run
  [52157172114](https://github.com/verl-project/verl/actions/runs/52157172114): the 2026-12-27 19:06 UTC wave, `main` `8cbf2fe2`, job node
  `xxx.xxx.xxx.203`, CANN 9.3.0.P036, `torch 2.13.0+cpu`, `vllm 0.34.0+empty`, `vllm_ascend 0.34.0rc2.dev315+g3a0a53115`. Exit 1; no training step.
- Job [160760139522](https://github.com/verl-project/verl/actions/runs/51994506828/job/160760139522), run
  [51994506828](https://github.com/verl-project/verl/actions/runs/51994506828): the 2026-12-26 19:07 UTC wave, `main` `8cbf2fe2`, job node
  `xxx.xxx.xxx.108`, CANN 9.3.0.P036, npu-smi 26.1.3, `torch 2.13.0+cpu`, `torch_npu 2.13.0.post1`, `vllm 0.34.0+empty`,
  `vllm_ascend 0.34.0rc2.dev309+g47226b0b1`. Exit 1 after 10 min 25 s; no training step.
- Job [160249097615](https://github.com/verl-project/verl/actions/runs/51833992812/job/160249097615), run
  [51833992812](https://github.com/verl-project/verl/actions/runs/51833992812): the 2026-12-25 19:07 UTC wave, `main` `8fcf000b`, job node
  `xxx.xxx.xxx.163`, CANN 9.3.0.P036, npu-smi 26.1.3, `torch 2.13.0+cpu`, `torch_npu 2.13.0.post1+dev20261216`,
  `vllm 0.34.0+empty`, `vllm_ascend 0.34.0rc2.dev299+gdb51d6a90`. Exit 1 after 10 min 19 s; no training step.
- First occurrence: job [159652827336](https://github.com/verl-project/verl/actions/runs/51649849308/job/159652827336), run
  [51649849308](https://github.com/verl-project/verl/actions/runs/51649849308), the 2026-12-24 19:07 UTC wave, `main` `57e365a0`, same image
  (log fetched by hand tonight: `data/2026-12-26/logs/backfill-r51649849308_159652827336_...log`).
- Last green: job [157949275005](https://github.com/verl-project/verl/actions/runs/51144710825/job/157949275005), run
  [51144710825](https://github.com/verl-project/verl/actions/runs/51144710825), the 2026-12-22 19:07 UTC wave, `main` `4323e8ec`.

## Root cause

Qwen3.5-2B sets `tie_word_embeddings: true` (its `config.json`, read tonight), so `lm_head.weight` is
`model.language_model.embed_tokens.weight`. `FSDP_APPLY_MODULES` in
`tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_5_2b_fsdp_turbo_npu.sh` lists both modules. FSDPTurbo's
`fully_shard_parallel_modules` calls `fully_shard` once per matched module and then on the root, so the two become separate FSDP
units that manage one parameter. torch 2.12 added `FSDPState._validate_no_duplicate_params` (identity check over
`_orig_param_uid` across all FSDP groups), which raises at the first forward. The check is absent at torch tags v2.10.0 and v2.11.0
and present at v2.12.0 and v2.13.0. The image moved to torch 2.13 with the vLLM 0.34.0 build (#9436, #9471); the script is unchanged
since 2026-11-09 (#8561). On the first night of that image (2026-12-23) the job died earlier, in vLLM's profile run, so this error
stayed hidden until the CANN 9.3.0.P036 build.

## Fix

Drop `model.language_model.embed_tokens:{}` and `lm_head:{}` from `FSDP_APPLY_MODULES`, so the tied weight stays in
the root FSDP unit. Same layout as verl's `apply_fsdp2` for tied models (`_select_fsdp2_wrap_targets`). The commit is `fc0cf506`,
`16a454fe` or `a1744596` depending on the base; the script is the same git blob (`46f2dabf`) in `16a454fe` and `a1744596`
(`fc0cf506` is no longer on the fork and was not re-read).

## Validation (2026-12-26, on `fc0cf506`, no NPU)

- `bash -n`: clean.
- Plan comparison (script evaluating `FSDP_APPLY_MODULES` by bash, patterns matched with FSDPTurbo's `module_name_match` semantics):
  `main` 6 patterns / 52 units, branch 4 patterns / 50 units; only `embed_tokens` and `lm_head` leave the unit list.
- CPU reproduction, 4 processes (dp 2 x fsdp 2), gloo, toy tied model wrapped as FSDPTurbo wraps; all four ranks agree:
  - torch 2.13.0+cpu: `main` layout raises the job's error; "drop `lm_head` only" raises the same error for
    `model.embed_tokens.weight`; branch layout runs with relative gradient error 0 on every parameter, tie preserved in `forward`,
    `state_dict()` lists both names.
  - torch 2.10.0+cpu: `main` and "drop `lm_head` only" run but break the tie into two parameters with separate gradients (relative
    error 0.67 to 1.0 on one FSDP rank; one copy gets no gradient on the other; the two copies sum to the reference). Branch layout:
    error 0.
- verl's `check_pr_title.py` and `check_pr_description.py`, run through a local wrapper that sets their environment variables:
  both accept.
- Read, not run: FSDPTurbo source at gitcode HEAD `9ad2e036` (`fully_shard_parallel_modules`; `export_hf_weights` works on
  pre-gathered name/tensor pairs and does not depend on the units); torch v2.13.0 `_fsdp_state.py`.
- **Not run:** `pre-commit run --all-files`, anything on an NPU, FSDPTurbo itself.

**Not established.** No training step has run on the torch 2.13 image through FSDPTurbo with either layout. Unverified on NPU: the
training steps, the weight sync through `export_hf_weights`, and memory with the 1.0 GB tied weight in the root unit under CPU offload.

**Supporting observation.** The sibling job `nightlyCI_grpo_qwen3_5_2b_fsdp2_vllm_ascend` (plain FSDP2, tied pair in the root unit)
passed on the same image and commit: job [160224609863](https://github.com/verl-project/verl/actions/runs/51826316515/job/160224609863)
in run [51826316515](https://github.com/verl-project/verl/actions/runs/51826316515), and again on 2026-12-26 on `main` `8cbf2fe2`:
job [160735955400](https://github.com/verl-project/verl/actions/runs/51986905954/job/160735955400) in run
[51986905954](https://github.com/verl-project/verl/actions/runs/51986905954).

## Duplicate-work checks (2026-12-26, repeated 2026-12-27)

- No issue or PR in verl-project/verl contains "already managed by another FSDP group" or "lm_head.weight is shared".
- No PR names `run_grpo_qwen3_5_2b_fsdp_turbo`; none mentions `FSDP_APPLY_MODULES`; "fsdp_turbo lm_head" has no open PR.
- Open PRs mentioning `tie_word_embeddings`: #9459, #9406, #7835. None touches the nightly script or `fsdp_turbo_impl.py`.
- 2026-12-27, same result. `tie_word_embeddings` now returns ten open PRs (#9459, #9406, #9329, #7835, #4551, #4174, #7503, #7960,
  #7341, #7483); their file lists were read, and none changes the nightly script or `verl/workers/engine/fsdp/fsdp_turbo_impl.py`.
  No open PR mentions `fsdp_turbo_impl`.

## Update 2026-12-27: the job failed a third time, branch rebased

- **Still failing.** The 2026-12-26 19:07 UTC wave: run [51994506828](https://github.com/verl-project/verl/actions/runs/51994506828), job
  [160760139522](https://github.com/verl-project/verl/actions/runs/51994506828/job/160760139522), `main` `8cbf2fe2`. The script exports the
  six-pattern plan (log line 1996 of `r51994506828_160760139522_nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend.log`), 17 lines carry
  the error, and the frames are the same as on 2026-12-25 (`transformer_impl.py:1446` -> `_fsdp_state.py:210` -> `_fsdp_state.py:223`,
  log lines 4150-4177). `Training Progress: 0%| 0/5` at log lines 3874 and 4231.
- **Rebased onto `origin/main` `8cbf2fe2`** (3 commits behind): `16a454fe` -> `a1744596`, clean. The fork head had moved to
  `16a454fe` on `3e5ad2c1` during 2026-12-26, outside the triage (commit date 11:43 +08:00); the record above named `fc0cf506`. The script
  is the same git blob before and after. Pushed with `--force-with-lease`; the compare API reports 1 commit ahead, 0 behind, one file
  with 5 insertions and 3 deletions.
- **Checked again on `a1744596`:** `bash -n` clean; verl's `check_pr_title.py` and `check_pr_description.py` accept the prepared title and
  body (run through a local wrapper, `data/2026-12-27/pr_gate.py`, that sets their variables in-process). The plan comparison and the CPU
  reproduction of 2026-12-26 were not repeated: `fc0cf506`, the commit they ran on, is no longer on the fork; `16a454fe` has its author
  date and the same one-file +5/−3 change, and the script blob is unchanged across the rebase.
- **Not established, unchanged.** Nothing was run on an NPU or with FSDPTurbo. No training step has run on the torch 2.13 image with
  either layout.

## Update 2026-12-29: superseded upstream by PR #9595, branch ON HOLD

- **Still failing, fifth night in a row.** The 2026-12-28 19:07 UTC wave: run [52365110815](https://github.com/verl-project/verl/actions/runs/52365110815),
  job [161966669864](https://github.com/verl-project/verl/actions/runs/52365110815/job/161966669864), `main` `5b337616`. The script exports the
  six-pattern plan (log line 1995 of `r52365110815_161966669864_nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend.log`), `Training Progress: 0%| 0/5`
  is at log lines 3923 and 4172, and 17 lines carry the same `ValueError` (first worker error at line 4170, the trainer's at 5221). The
  frames are unchanged (`transformer_impl.py:1446` -> `_fsdp_state.py:210` -> `_fsdp_state.py:223`, log lines 4143–4170). No NPU,
  HCCL or driver error. `main` `5b337616` still lists both modules (`run_grpo_qwen3_5_2b_fsdp_turbo_npu.sh:44–49`).
- **The fourth night, read tonight.** The 2026-12-27 19:06 UTC wave: run [52157172114](https://github.com/verl-project/verl/actions/runs/52157172114),
  job [161281424054](https://github.com/verl-project/verl/actions/runs/52157172114/job/161281424054), `main` `8cbf2fe2`, the same image as
  tonight. 17 error lines, `0/5` at log lines 3953 and 4487, exit 1 at line 5355 (log `ref-r52157172114_161281424054_...log`, fetched by hand).
  The 2026-12-28 triage run read this wave and updated the PR body before it exited 1. It wrote no report, audit record or memory entry.
- **Upstream now has the fix: [verl-project/verl#9595](https://github.com/verl-project/verl/pull/9595)**,
  `[docker, ci] fix: update CANN images and repair Ascend training tests`. Opened 2026-12-28 08:52 UTC by renjunying2, one commit `a4d0511b`,
  open, not a draft, approved by wucong25 at 11:19 and 11:20 UTC, mergeable. Its only check that is not green is `license/cla`, pending:
  "Contributor License Agreement is not signed yet". Of its six files, three are Ascend Dockerfiles and three are scripts:
  - `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_5_2b_fsdp_turbo_npu.sh`: removes the same two entries. The resulting
    `FSDP_APPLY_MODULES` has the same four patterns as this branch (its blob `a48cb0c9bc3`, this branch's `46f2dabf`). Only the
    comment text differs, and #9595 also deletes the stale `# dependency:` line at the top.
  - `tests/special_npu/run_qwen3_5_2b_fsdp_turbo.sh`: the same change in the E2E script, which this branch does not touch. The PR
    body cites this job's first occurrence, job [159652827336](https://github.com/verl-project/verl/actions/runs/51649849308/job/159652827336).
  - The VeOmni nightly script: see the other record.
- **Correction: the E2E script is not orphaned.** The PR body says no workflow runs it. It is step-02 of the VLM job of
  `e2e_ascend.yml` (line 238). `precision-test-npu.yml` ("Precision tests (Ascend)") calls that workflow for PRs, and the step fails
  the same way on `main`: job [160407714227](https://github.com/verl-project/verl/actions/runs/51877625469/job/160407714227) in run
  [51877625469](https://github.com/verl-project/verl/actions/runs/51877625469) (2026-12-26, the head of PR #9513 merged into `main`
  `8fcf000b`). Six-pattern plan at log line 4502, 17 error lines from 6565, `0/1` steps, exit 1. So this bug also turns PR CI red,
  outside the nightly this watch reads. Log fetched tonight: `ref-r51877625469_160407714227_e2e_ascend_vlm_main.log`.
- **What #9595's own CI ran on an NPU.** Run [52260451486](https://github.com/verl-project/verl/actions/runs/52260451486), job
  [161734808310](https://github.com/verl-project/verl/actions/runs/52260451486/job/161734808310) ("E2E Ascend testing for RL training
  scenarios of VLM models"), passed in 22 min 55 s. It checked out the PR head merged into `main` `414dbe46` (`5a581a22`), on CANN
  9.3.0.P036, `torch 2.13.0+cpu`, `torch_npu 2.13.0.post1`, `vllm 0.34.0+empty`, `vllm_ascend 0.34.0rc2.dev315+g3a0a53115`: the stack
  tonight's nightly ran. Step-02 exported the four-pattern plan and reached `Training Progress: 100%|██████████| 1/1 [00:55<00:00, 55.96s/it]`.
  That log has no duplicate-parameter error, no traceback and no NPU error code, and `timing_s/update_weights` is 5.87 s. Log fetched
  tonight: `ref-r52260451486_161734808310_e2e_ascend_vlm_pr9595.log`.
- **The limit of that evidence.** The step had no training signal. `critic/score/mean` is `0.0` and `response_length/mean` is `128.0`
  with `clip_ratio 1.0` (the script's default `MAX_RESPONSE_LENGTH=128`), so `actor/pg_loss`, `actor/grad_norm` and `actor/kl_loss` are
  all exactly `0.0`. The plain-FSDP2 step before it in the same job had one (`critic/score/mean 0.287`, `actor/grad_norm 0.383`). The
  pass shows that the four-pattern plan builds under FSDPTurbo on torch 2.13 and runs one generation, log-prob pass, update and weight
  sync. It does not show a non-zero gradient reaching the tied weight through FSDPTurbo. The CPU reproduction of 2026-12-26 is still
  the only gradient check.
- **Branch on hold, not pushed.** It stays at `a1744596` on `8cbf2fe2`. `main` has moved 5 commits, to `5b337616`, and neither
  FSDP-Turbo script changed in between, so the branch would still apply cleanly. Do not open a PR from it while #9595 is open. If
  #9595 is closed without merging, rebase first and repeat the duplicate-work checks. Once #9595 merges, the branch is superseded:
  do not open a PR from it. Checked tonight without pushing: verl's `check_pr_title.py` and `check_pr_description.py` accept the
  prepared title and the amended body (run through a local wrapper, `data/2026-12-29/pr_gate.py`). `bash -n` is clean on the
  script at `a1744596`, and the branch is still the one-file change against `8cbf2fe2` (5 insertions, 3 deletions).
- **Still not established.** The nightly job has not completed a training step on the torch 2.13 image: five nights, `0/5` each.
  After #9595 is on `main`, read the job's log for `Training Progress 5/5`.
- **Duplicate-work checks, repeated 2026-12-29.** No issue carries the error text. `tie_word_embeddings` returns the same ten open
  PRs. No PR's text names the nightly script or mentions `FSDP_APPLY_MODULES` or `fsdp_turbo_impl`. The title and body of #9595 name
  neither the error text nor the variable, and text search does not see diffs: #9595 surfaced through the VeOmni job's terms
  (`IterationDetails`, `VLLM_VERSION`), not through this signature's.
- **Sibling still green.** `nightlyCI_grpo_qwen3_5_2b_fsdp2_vllm_ascend` passed tonight on the same commit: job
  [161928555507](https://github.com/verl-project/verl/actions/runs/52353976951/job/161928555507) in run
  [52353976951](https://github.com/verl-project/verl/actions/runs/52353976951).

## Update 2026-12-30: #9595 merged, branch SUPERSEDED, fix observed on `main`

- **#9595 merged** on 2026-12-29 03:12:55 UTC as `24878524337fba57a33dbe4cbc7716a89b9b117d` (six files, +7/−12). On `main`
  `21dd82ab` the nightly script's `FSDP_APPLY_MODULES` no longer lists `embed_tokens` or `lm_head`; both scripts carry the comment
  "Qwen3.5-2B ties embed_tokens and lm_head. Let the root FSDP group own their shared weight." (`git grep` tonight).
- **Last failure, on the last tree without the fix; 6th recorded failure.** PR [#9611](https://github.com/verl-project/verl/pull/9611)
  (a draft that adds a `pull_request` trigger to `nightly_ascend.yml` and switches its runner labels; workflow file only), run
  [52434346956](https://github.com/verl-project/verl/actions/runs/52434346956), job
  [162320254459](https://github.com/verl-project/verl/actions/runs/52434346956/job/162320254459), 2026-12-29 07:43 UTC. Its merge ref
  `82c9332d` is the PR head `826a9095` on `main` `5b337616`, the commit of the 2026-12-28 waves, so it predates #9595. Runner label
  `linux-aarch64-a3-800i-verl-karc-feds-16`, karmada cluster `karc`, job node `ascend910c-03`. The six-pattern plan is at log line
  2009 of `r52434346956_162320254459_nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend.log`, `Training Progress: 0%| 0/5` at line
  3839, 17 lines carry the `ValueError` (first at line 4141, frames `_fsdp_state.py:311` -> `:140` -> `:210` -> `:223`), exit 1 after
  10 min 26 s. Stack: `torch 2.13.0+cpu`, `torch_npu 2.13.0.post1`, `vllm 0.34.0+empty`, `vllm-ascend 0.34.0rc2.dev322+gfea89cea0`.
- **Fix observed on `main`.** The 2026-12-29 19:07 UTC wave: run [52592922512](https://github.com/verl-project/verl/actions/runs/52592922512),
  job [162738781279](https://github.com/verl-project/verl/actions/runs/52592922512/job/162738781279), `main` `21dd82ab`, job node
  `xxx.xxx.xxx.203`, cluster `mind-third-ci`, CANN 9.3.0.P036, `torch 2.13.0+cpu`, `torch_npu 2.13.0.post1`, `vllm 0.34.0+empty`,
  `vllm-ascend 0.34.0rc2.dev327+g5fb14b7c4`. Log `ref-r52592922512_162738781279_..._fsdp_turbo_vllm_ascend.log` (fetched by hand):
  the four-pattern plan at line 1996, no line with "is shared with a parameter already managed", no `##[error]` line, and
  `Training Progress: 100%|██████████| 5/5 [04:24<00:00, 48.00s/it]` at lines 4800–4801.
- **The open item is closed: the job now trains on the torch 2.13 image through FSDPTurbo.** This is the check the 2026-12-29
  record asked for. From the two `step:` lines of that log (4184 and 4839):

  | metric | step 1 | step 5 |
  |---|---|---|
  | `critic/score/mean` | 0.28125 | 0.42750 |
  | `response_length/mean` | 1431.4 | 1340.4 |
  | `actor/pg_loss` | 0.0802 | 0.1097 |
  | `actor/grad_norm` | 1.4833 | 0.7906 |
  | `actor/kl_loss` | 0.0 | 0.000666 |
  | `timing_s/update_weights` | 5.55 s | 5.44 s |
  | `training/rollout_probs_diff_valid` | 1.0 | 1.0 |

  The scores are non-zero and the gradient norm is non-zero, so unlike #9595's one-step E2E run, a training signal reached the
  actor. Both steps log a weight sync. I read steps 1 and 5 only. What the log does not show: the gradient on the tied weight
  itself. That is still covered only by the CPU reproduction of 2026-12-26.
- **Also green on the new karc label.** The same job passed in PR #9611's second run, whose merge ref `bc0979d2` is on a `main` that
  contains #9595: job [162495776462](https://github.com/verl-project/verl/actions/runs/52522494478/job/162495776462) in run
  [52522494478](https://github.com/verl-project/verl/actions/runs/52522494478) (GitHub conclusion; log not read).
- **Branch superseded: do not open a PR from it.** It stays at `a1744596` on `8cbf2fe2`, not rebased and not pushed. A PR from it
  would re-apply a change that `main` already has. Delete the branch and this record when convenient.

## Provenance note

The 2026-12-25 triage run analysed the first occurrence and left a PR body behind
(`ci-fix-ascend-fsdp-turbo-tied-lm-head.body.md`) before it exited 1. It pushed no branch (fork refs had none) and wrote no audit
record and no memory entry. Tonight's run re-derived the cause, wrote and pushed the branch, and rewrote the body from its own checks.
