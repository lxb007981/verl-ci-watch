> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.
>
> **SUPERSEDED on 2026-12-10 — do not open a PR from this branch or with this body.** Upstream #9146
> (`6b7718cb`, merged 2026-12-09 10:52 UTC) fixed the same defect in the same file with a different
> implementation, and the 2026-12-09 nightly waves ran without the UB overflow.
>
> **Status: UNVERIFIED candidate.** The change was never compiled, let alone run, on any Ascend
> device (the triage has no NPU and no triton-ascend compiler). It passed `python -m py_compile`
> only. Do not open this PR until it has been compiled and run once on an A3 (`Ascend910_9362`)
> node; it may not be sufficient on its own (see "Test").

### What does this PR do?

Fixes the nightly Ascend regression introduced by #9106: since `6e66ef71` landed, all eight
vLLM jobs of `nightly_ascend.yml` die at step 1 when the Triton-Ascend fused linear cross-entropy
forward kernel is first compiled:

```
File ".../verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py", line 634, in efficient_entropy_forward
    efficient_entropy_kernel_general_mainloop[(min(total_mainloop_tiles, num_cube_cores),)](
triton.compiler.errors.MLIRCompilationError:
loc("/tmp/tmp.../kernel.mlir":4:3): error: ub overflow, requires 2129920 bits while 1572864 bits available!
```

`1572864` bits is the 192 KB unified buffer of the A3 target (`bishengir-compile --target=Ascend910_9362`);
the kernel now asks for 260 KB. Before #9106 the same kernel (block sizes `64 x 256 x 128`) compiled
and ran in every nightly.

#9106 moved the target-logit extraction into `efficient_entropy_kernel_general_mainloop` and placed
it *after* the softmax statistics, so the `(M, N)` fp32 `logits` tile stays live across
`logits_for_lse` / `exp_logits` and is then read by `tl.gather`. This change:

1. moves the target-logit extraction in front of the softmax statistics, so `logits` is no longer
   live across them;
2. for the single-query case (`topk == 1`, i.e. `BLOCK_SIZE_Q == 1`, which is what every nightly job
   uses) replaces `tl.gather(logits, safe_col, axis=1)` with a one-hot masked sum,
   `tl.sum(tl.where(offs_bn[None, :] == safe_col, logits, 0.0), axis=1)[:, None]`, which does not
   gather over the `(M, N)` tile.

Both steps produce the same values as the current code (the extraction and the statistics only read
`logits`; adding zeros to the selected logit is exact). `topk > 1` still uses `tl.gather`.

Search query: https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+lce_asc
and https://github.com/verl-project/verl/issues?q=ub+overflow (only #7950, an older 910B report on the
pre-reorganisation kernel, closed).

AI assistance: this branch was prepared by an automated CI-triage agent from job logs. A human
must review every line and run the tests below before opening the PR.

### Test

- Done by the agent: `python -m py_compile` on `lce_asc.py` (clean); the one-hot masked sum was
  checked against direct indexing in plain Python (300 random tiles incl. `inf` / `-inf` / `NaN` /
  `-0.0`, 0 mismatches). **Nothing was compiled or run on NPU.**
- Not done (needs an A3 node), in this order:
  1. `bash tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_0_6b_fsdp2_vllm_npu.sh` (fastest failing job,
     `quick_start_qwen3_0_6b_fsdp2_vllm_ascend`) — confirms the forward kernel compiles.
  2. `pytest -sv tests/utils/kernel/linear_cross_entropy/test_linear_cross_entropy_on_gpu.py -k triton`
     — the #9106 regression tests must still pass.
  3. Nightly jobs that should verify it: `quick_start_qwen3_0_6b_fsdp2_vllm_ascend`,
     `quick_start_qwen3_0_6b_megatron_vllm_ascend`, `nightlyCI_grpo_qwen3_5_2b_fsdp2_vllm_ascend`,
     `nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend`, `nightlyCI_gspo-qwen3-8b-fsdp2-vllm_ascend`,
     `nightlyCI_ppo-qwen3-8b-fsdp-vllm_ascend`, `nightlyCI_grpo_qwen3_vl_8b_Instruct_fsdp2_vllm_ascend`,
     `nightlyCI_gspo-qwen3-30b-megatron-vllm_ascend` (all eight failed on 2026-12-08/09 on `da2978ea`).

### Known gaps

- If the forward still overflows after step 1+2, the next lever is the tile size (`block_n = 256` ->
  `128` in `efficient_entropy_forward`), which changes performance and needs a benchmark.
- #9106 also added an extra `(M, N)` temporary to the backward kernel
  (`efficient_entropy_backward_kernel_general_d_logits_split_N`, `probs = tl.where(...)`). The backward
  was never reached in the failing nightlies, so it may have the same problem on A3; this branch does
  not touch it.
- The #9106 author validated on Ascend 950PR, not on A3; worth pinging them.

- [ ] Once your PR is ready for CI, send a message in the `ci-request` channel.
- [ ] If your PR is related to the `recipe` submodule, update the reference.
