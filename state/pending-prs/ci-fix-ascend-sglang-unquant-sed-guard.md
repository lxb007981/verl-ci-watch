# Pending fix branch — ci-fix/ascend-sglang-unquant-sed-guard

> **STATUS 2026-12-17: the job is green in the nightly for the second night on #9189 (job [153623298675](https://github.com/verl-project/verl/actions/runs/49854741360/job/153623298675), `main` `fa48fb09`, 15/15 steps and all five checks passed; see `ci-fix-ascend-sglang-drop-enable-dp-attention.md`). Still superseded: do not open a PR from this branch. Not rebased, not pushed; it stays on the fork at `c6bcbb9d` for a human to delete.**

> **STATUS 2026-12-16: SUPERSEDED UPSTREAM. Do not open a PR from this branch. Not rebased, not pushed.**
> - [#9189](https://github.com/verl-project/verl/pull/9189) merged 2026-12-15 12:34 UTC (`d1307cae`) and deletes the five-line `sed` block from the nightly script. `git grep` for `unquant.py` and `26032` on `origin/main` `91b5caeb` finds nothing under `tests/`, `examples/`, `.github/` or `scripts/`.
> - The signature was not reached again in the 2026-12-14 17:09 UTC wave ([151847007636](https://github.com/verl-project/verl/actions/runs/49344081505/job/151847007636)): the block ran at log lines 664–666 without a `SyntaxError`, and the job failed one step later on `enable_dp_attention` (see `ci-fix-ascend-sglang-drop-enable-dp-attention.md`).
> - The branch stays on the fork at `c6bcbb9d` for a human to delete.

> **STATUS 2026-12-14: unchanged (on hold / superseded-in-flight, not rebased, not pushed).**
> - The `sed` block again ran without a `SyntaxError` in the 2026-12-13 17:08 UTC wave
>   ([151157612124](https://github.com/verl-project/verl/actions/runs/49138466646/job/151157612124), log lines 664-666,
>   `main` `9cd40aac`). The job still fails one step later, on `enable_dp_attention`
>   (see `ci-fix/ascend-sglang-drop-enable-dp-attention`).
> - [#9189](https://github.com/verl-project/verl/pull/9189) is still open (updated 2026-12-14 07:11 UTC, head
>   `b82c3471`) and still deletes the `sed` block. The branch stays on the fork at `c6bcbb9d`.

> **STATUS 2026-12-12: on hold / superseded-in-flight, not rebased, not pushed.**
> - Open upstream PR [#9189](https://github.com/verl-project/verl/pull/9189) (updated 2026-12-11 12:40 UTC, head
>   `eb71217c`) deletes the five-line `sed` block from `run_grpo_qwen3_30b_megatron_sglang_npu.sh` altogether and reports
>   15/15 DAPO steps passing all five A3 baseline checks on 16 NPUs without it.
> - Do not open a PR from this branch; delete it with its two files once #9189 merges.

> **STATUS 2026-12-10: not rebased, not pushed. The signature was not reached, and on the new image it no longer
> looks reachable. The job fails one step later, on a different defect with its own branch.**
> - #9134 (`24385f9d`) moved the SGLang image to v1.0.0. The 2026-12-09 waves were the first on it
>   ([148496042399](https://github.com/verl-project/verl/actions/runs/48357887956/job/148496042399)). The script's
>   `sed` block ran there (log lines 663-666) and no `SyntaxError` followed; the job died in
>   `ServerArgs(**args)` on `TypeError: Unexpected keyword argument 'enable_dp_attention'`.
> - Read tonight from the `v1.0.0` `unquant.py` through the GitHub API, not executed: the two substitution patterns
>   (`weight=[layer.w13_weight]`, `weight=[layer.w2_weight]`) match nothing, and the line-number comment-out
>   `314,318` lands on five whole rows of `_BF16_SPLITK_TUNED_TACTICS`, a bf16 GEMM tuning table on the ROCm
>   gfx95/gfx115 path. Commenting out dict rows is syntactically harmless. So on this image `main`'s block is a
>   no-op for NPU and this branch's guard would take its `else` branch.
> - The new failure is covered by `ci-fix/ascend-sglang-drop-enable-dp-attention` (same script, line 184).
> - This branch stays on the fork at `c6bcbb9d` (on `d8814ac5`); it was not rebased on 2026-12-09 or 2026-12-10.
>   For the human: on the 1.0.0 image the smaller change named in the body (delete the five-line block) is probably
>   the better PR. Whether #26032 needs a workaround on v1.0.0 is still not established; no verl job has run a
>   weight update on it.

> **STATUS 2026-12-08: prepared and pushed. Not run on an NPU. No PR was opened.**
> - Commit `c6bcbb9d` on `origin/main` `d8814ac5`, one commit, one file: ten lines added, three removed.
> - The job fails on `main` for a second reason that this branch does not address: verl `main` needs SGLang 1.0.0
>   (#9078) and the image has v0.5.20. After this change expect the job to die at
>   `verl/workers/rollout/sglang/http_server_engine.py:62` on `admin_auth_headers` instead.

- **Branch:** `ci-fix/ascend-sglang-unquant-sed-guard` (one commit, `c6bcbb9d`, on `origin/main` `d8814ac5`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-sglang-unquant-sed-guard
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-sglang-unquant-sed-guard
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-sglang-unquant-sed-guard.body.md` (no PR opened)
- **PR title:** `[ci] fix: apply the SGLang #26032 workaround only where its block exists`
- **Prepared:** 2026-12-08. First committed as `bf8012bc` on `ebbb6a8c`; `main` moved to `d8814ac5` (#9110, QAT kernels,
  no file in common) before the push, so it was rebased once. `git range-diff` reports the commit `=`.
- **Not run on NPU.** Validation is log analysis plus the CPU checks below.
- **Verdict of the failure:** `VERL_BUG` in a verl CI script.

## Target job / run

- Job: `nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend` (17:08 UTC wave, image `verl:latest-sglang-a3-ubuntu`,
  script `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh`, 16 NPUs, 15 steps)
- **Failing:** run 47875060061, job 146824410532 (2026-12-07, trainer started 18:06:19 UTC, `main` `8fe1cc2a`, pod
  `10.0.4.172`, driver `25.5.1`) — https://github.com/verl-project/verl/actions/runs/47875060061/job/146824410532
- Log: `data/2026-12-08/logs/r47875060061_146824410532_nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend.log`

## Root cause

Lines 5-9 of the script are a "temporary fix" for sgl-project/sglang#26032. They comment out lines 314-318 of
`/sglang/python/sglang/srt/layers/quantization/unquant.py` **by line number** and rewrite two call sites. That fits
SGLang v0.5.10, where those lines are the `if _is_npu:` block that transposes the MoE weights in place.

#8955 (`de8f154d`) moved `latest-sglang-a3-ubuntu` to the CANN 9.1.0 image, built from
`docker/ascend/Dockerfile.ascend.sglang_9.1.0_a3` with SGLang `v0.5.20`. There the block no longer exists and lines
314-318 are a blank line and the first four lines of the signature of `_bf16_gemm_dispatch_impl`. Commenting them out
leaves the `)` on line 320 unmatched, and every process that imports `sglang.srt.layers.quantization.unquant` dies.
The mirror the nightly pulls from served the old image until at least 04:58 UTC on Dec 7 and the new one by the 17:08
wave. Last night the waves still ran on the old image, so this is the first night the patch meets v0.5.20.

## Evidence

- 16 workers fail in `WorkerDict.actor_rollout_ref_init_model()`. First traceback, log:6197-6231:

```
File "/__w/verl/verl/verl/workers/engine_workers.py", line 730, in init_model
    rollout_cls: type[BaseRollout] = get_rollout_class(rollout_config.name, rollout_config.mode)
File "/__w/verl/verl/verl/workers/rollout/base.py", line 160, in get_rollout_class
    rollout_module = importlib.import_module(module_name)
File "/__w/verl/verl/verl/workers/rollout/sglang/sglang_rollout.py", line 25, in <module>
    from sglang.srt.weight_sync.utils import _preprocess_tensor_for_update_weights
  ...
File "/sglang/python/sglang/srt/layers/quantization/unquant.py", line 320
    ) -> torch.Tensor:
    ^
SyntaxError: unmatched ')'
```

- The driver then raises `ray.exceptions.RayTaskError(SyntaxError): <no detail available>` (log:6250). The training step
  is recorded `success` on GitHub: its last line is `"$@" | tee $LOG_DIR/$SCRIPT_NAME.log` under `set -x` without
  `pipefail` (line 243). Only the checking-script step fails, with `ValueError: 日志中无有效step` (log:6292-6305).
- Image, from the job's own `pip list`: CANN toolkit 9.1.0 (log:50), sglang 0.5.20 (log:379), sgl-kernel-npu 2026.9.0
  (log:378), torch 2.10.0 / torch-npu 2.10.0.post6 (log:397, 400), Python 3.12.13 (log:6203), triton 3.5.0 /
  triton-ascend 3.2.2 (log:408-409), megatron-core 0.18.0 / megatron-bridge 0.5.0 (log:283-284).
- Before the failure the Megatron actor engine was built on the 16 ranks: `> number of parameters on (tensor,
  pipeline) model parallel rank (3, 0): 2206808064` (log:1991, 2345), with `use_mbridge: True` (log:866). That is the
  step that failed for 58 nights on the missing `megatron.bridge` module; it passes on this image.
- Upstream files, fetched from the sgl-project/sglang tags through the GitHub API (not executed):
  - v0.5.10 `unquant.py` (sha256 `12041329…`): lines 314-318 are the `if _is_npu:` block; `weight=[layer.w13_weight]`
    at line 632 and `weight=[layer.w2_weight]` at line 656.
  - v0.5.20 `unquant.py` (sha256 `9f071f09…`): line 314 blank, 315 `def _bf16_gemm_dispatch_impl(`, 320 `) -> torch.Tensor:`.
    The file has no `npu_format_cast` and no `weight=[layer.w13_weight]`. Its NPU branch calls
    `layer.w13_kernel.process_weights_after_loading(layer, "w13")` (lines 833-839).
  - v0.5.20 `hardware_backend/npu/quantization/moe_methods.py:895-925`: `NPUUnquantMoEMethod.process_weights_after_loading`
    only format-casts the weight; `apply` passes `transposed=False`. So the in-place transpose that caused #26032 is
    not in that path. The upstream issue was closed by GitHub's stale bot on 2026-07-22 ("automatically closed due to
    inactivity"), not by a linked fix. Whether weight updates work on v0.5.20 was not run.
- Only `nightly_ascend.yml:328` runs this script, on `latest-sglang-a3-ubuntu`. No other script under
  `tests/special_npu` edits `/sglang/python`.

## The change

```bash
FILE="/sglang/python/sglang/srt/layers/quantization/unquant.py"
if grep -q 'weight\.data = npu_format_cast(weight\.data)' "$FILE"; then
    sed -i '/^        if _is_npu:$/,/weight\.data = npu_format_cast(weight\.data)/s/^/        # /' "$FILE"
    sed -i 's/weight=\[layer\.w13_weight\]/weight=[layer.w13_weight.transpose(1, 2)]/' "$FILE"
    sed -i 's/weight=\[layer\.w2_weight\]/weight=[layer.w2_weight.transpose(1, 2)]/' "$FILE"
else
    echo "SGLang issue 26032 workaround does not apply: NPU MoE weight block not found in $FILE"
fi
```

plus three comment lines above it. The two substitutions are unchanged.

## Checks run on 2026-12-08 (CPU only; Python 3.14.4, no SGLang, no NPU)

Scratch helpers are under `work/scratch/` (ephemeral). Each was run on the final head `c6bcbb9d`; the two `main`
controls were repeated on `main` `d8814ac5`.

| script | upstream `unquant.py` | lines changed | compiles |
|---|---|---|---|
| `main` | v0.5.10 | 7 (314-318; 632; 656) | yes |
| `main` | v0.5.20 | 5 (314-318) | **no: `unmatched ')'`, line 320** |
| branch | v0.5.10 | 7 | yes |
| branch | v0.5.20 | 0 | yes |
| `main` | v0.5.10 with 3 lines inserted at the top | 7, wrong lines (314-316) | no: `'(' was never closed` |
| branch | same shifted copy | 7 (317-321; 635; 659) | yes |

- `cmp`: `main`'s and the branch's v0.5.10 results are byte-identical. The branch's v0.5.20 result is byte-identical to
  the upstream file.
- The block's `bash` exit status is 0 in every case, including `main` on v0.5.20: the corruption is silent.
- Manual reproduction from the PR body, run as written: `curl` of the raw v0.5.20 file (byte-identical to the API copy),
  then `sed -i '314,318s/^/        # /'`, then `python -m py_compile`: `SyntaxError: unmatched ')'`, line 320.
- `bash -n` on the script: clean. `check_license`, `check_device_api_usage`, `check_import_boundaries` (323 files),
  `validate_structure`, `compileall` with `-W error`: all exit 0 on `c6bcbb9d`. The naming hook's two greps find
  nothing. There is no shell linter in verl's hook list.
- verl's PR gate on the prepared title and body: `check_pr_title.py` and `check_pr_description.py` both accept.
- **Not run:** the full pre-commit suite, anything on an NPU.

## Not established

- Whether SGLang v0.5.20 needs a different workaround for #26032. By source it does not; no job has run a weight
  update on it.
- The job cannot go green from this branch alone. Its next failure is the SGLang version gap, which has no branch:
  `ci-fix/sglang-npu-init-before-server-args` and this one remove the two defects that come before it.
- The script's missing `pipefail` is not part of this branch.

## Duplicate-work checks (2026-12-08)

- `gh search prs --repo verl-project/verl "unquant.py"` and `"26032"`: nothing. Issues for `admin_auth_headers` and
  `nightly ascend sglang`: nothing.
- File lists of the 51 open PRs matching `nightly_ci_ascend`, `special_npu`, `unquant`, `26032`, `nightly_ascend` or
  `ascend sglang`: none changes this script.
- No PR exists from the branch (search API, `head:ci-fix/ascend-sglang-unquant-sed-guard`: 0).

## For whoever opens the PR

- verl's `CLAUDE.md` does not accept pure code-agent PRs. A human has to review every changed line and be able to
  defend it. None of this was reviewed by a human.
- Decide between this guard and deleting the five lines outright if the v0.5.10 image is no longer supported; the PR
  body names both.
- To verify on NPU: the job's next log must have no `SyntaxError: unmatched ')'`. Read the log, not the step's
  conclusion, until the script gets `pipefail`.
