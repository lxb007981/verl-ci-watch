# Audit record (superseded) — ci-fix/ascend-lce-triton-mainloop-ub-overflow

> **STATUS 2026-12-10: SUPERSEDED. The defect is fixed on `main`; do not open a PR from this branch or with this body.**
> - Fixed upstream by #9146, "[training_utils, hardware] fix: avoid Ascend 910 UB overflow and sync lock in Triton
>   linear cross-entropy", merged 2026-12-09 10:52 UTC as `6b7718cb`. Same file, one commit, 67 insertions and
>   49 deletions. Its implementation differs from this branch: the target logits are written by a separate kernel
>   again, with `tl.atomic_add` into zero-initialized `target_logits` and `block_q = 64` kept "so Ascend 910 (192KB
>   UB) keeps sub-block splitting enabled" (its comment), instead of a reorder inside the mainloop.
> - Confirmed by the 2026-12-09 waves, the first on `6b7718cb`'s descendant `24385f9d`: no `MLIRCompilationError`
>   and no `ub overflow` in any of the six collected logs. Five of the eight jobs that failed on this signature on
>   2026-12-08 concluded `success` (jobs 148537794778, 148537794890, 148537795043, 148537795525 in
>   [run 48369580116](https://github.com/verl-project/verl/actions/runs/48369580116) and 148583637533 in
>   [run 48382389017](https://github.com/verl-project/verl/actions/runs/48382389017)); the other three
>   (PPO 8B, GSPO 8B FSDP2, Qwen3-VL) ran 15/15 steps and failed only the metric check.
> - The branch was **not** rebased or pushed on 2026-12-10: a rebase would put a second fix for the same code on
>   top of the merged one. It stays on the fork at `b12bd240` (on `16b9826e`).
> - Housekeeping for the human: delete this audit record, its `.body.md`, and the fork branch.

- Date: 2026-12-09
- Branch: `ci-fix/ascend-lce-triton-mainloop-ub-overflow` (one commit on top of `origin/main` `16b9826e`)
- Fork branch URL: https://github.com/lxb007981/verl/tree/ci-fix/ascend-lce-triton-mainloop-ub-overflow
- Compare: https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-lce-triton-mainloop-ub-overflow
- PR title: `[training_utils] fix: extract target logits before the softmax stats in the Ascend Triton LCE mainloop`
- PR body: `state/pending-prs/ci-fix-ascend-lce-triton-mainloop-ub-overflow.body.md`
- Status: **SUPERSEDED on 2026-12-10 by #9146 (`6b7718cb`).** Until then: UNVERIFIED candidate — `py_compile` only;
  never compiled or run on any Ascend device.

## Signature

`<job>::mlir-compilation-error-ub-overflow-efficient-entropy-mainloop-lce-asc`

## Target jobs / runs (all on `main` `da2978ea`)

- run 48114576229: jobs 147648393009 (`nightlyCI_ppo-qwen3-8b-fsdp-vllm_ascend`), 147648393594
  (`nightlyCI_grpo_qwen3_vl_8b_Instruct_fsdp2_vllm_ascend`)
- run 48125958788: jobs 147688882250 (`nightlyCI_grpo_qwen3_5_2b_fsdp2_vllm_ascend`), 147688882301
  (`quick_start_qwen3_0_6b_fsdp2_vllm_ascend`), 147688882318 (`nightlyCI_gspo-qwen3-30b-megatron-vllm_ascend`),
  147688882392 (`quick_start_qwen3_0_6b_megatron_vllm_ascend`)
- run 48138501462: jobs 147733380260 (`nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend`), 147733380842
  (`nightlyCI_gspo-qwen3-8b-fsdp2-vllm_ascend`)

## Root cause

#9106 (`6e66ef71`, merged 2026-12-08 04:49 UTC) moved target-logit extraction into
`efficient_entropy_kernel_general_mainloop` (`verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py`),
after the softmax statistics. Since then the kernel fails to compile on A3
(`bishengir-compile --target=Ascend910_9362`): `MLIRCompilationError: ub overflow, requires 2129920 bits
while 1572864 bits available` (260 KB vs the 192 KB UB), raised from `lce_asc.py:634` at the first training step.
The PR was validated on Ascend 950PR only. Before it, the same kernel compiled in every nightly.

## Fix

Move the extraction before the statistics; for `topk == 1` use a one-hot masked sum instead of `tl.gather`
over the `(M, N)` tile. Same values.

## Validation

- `python -m py_compile` clean.
- One-hot masked sum vs direct indexing in plain Python: 0 mismatches over 300 random tiles.
- Not compiled, not run on NPU. If still overflowing: next lever is `block_n = 256 -> 128` (perf impact).
- The backward kernel's #9106 change (extra `probs` temporary) was never reached and is untouched.

## Notes for the human reviewer

- Same file as `ci-fix/ascend-lce-triton-driver-config` (different hunk: `_ensure_ascend_triton_driver`).
  That branch's signature is masked until this one compiles.
- Compile + run once on an A3 node (fastest: `quick_start_qwen3_0_6b_fsdp2_vllm_ascend`) before opening a PR.
