# Pending fix branch — ci-fix/ascend-fsdp-turbo-tied-lm-head

- **PR title (for the human to reuse):** `[ci, fsdp] fix: keep tied embed_tokens and lm_head in one FSDP unit in the Qwen3.5-2B FSDP-Turbo nightly`
- **Branch:** `ci-fix/ascend-fsdp-turbo-tied-lm-head` (one commit, `fc0cf506`, on `origin/main` `8fcf000b`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-fsdp-turbo-tied-lm-head
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-fsdp-turbo-tied-lm-head
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-fsdp-turbo-tied-lm-head.body.md` (no PR opened)
- **Prepared and pushed:** 2026-12-26. One file, 5 insertions, 3 deletions.
- **Signature:** `nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend::valueerror-parameter-lm-head-weight-shared-with-a-parameter-already-managed-by-another-fsdp-group`
- **Verdict:** `VERL_BUG`

## Target jobs / runs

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

`fc0cf506`: drop `model.language_model.embed_tokens:{}` and `lm_head:{}` from `FSDP_APPLY_MODULES`, so the tied weight stays in
the root FSDP unit. Same layout as verl's `apply_fsdp2` for tied models (`_select_fsdp2_wrap_targets`).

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
in run [51826316515](https://github.com/verl-project/verl/actions/runs/51826316515).

## Duplicate-work checks (2026-12-26)

- No issue or PR in verl-project/verl contains "already managed by another FSDP group" or "lm_head.weight is shared".
- No PR names `run_grpo_qwen3_5_2b_fsdp_turbo`; none mentions `FSDP_APPLY_MODULES`; "fsdp_turbo lm_head" has no open PR.
- Open PRs mentioning `tie_word_embeddings`: #9459, #9406, #7835. None touches the nightly script or `fsdp_turbo_impl.py`.

## Provenance note

The 2026-12-25 triage run analysed the first occurrence and left a PR body behind
(`ci-fix-ascend-fsdp-turbo-tied-lm-head.body.md`) before it exited 1. It pushed no branch (fork refs had none) and wrote no audit
record and no memory entry. Tonight's run re-derived the cause, wrote and pushed the branch, and rewrote the body from its own checks.
