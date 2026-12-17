# Pending fix branch — ci-fix/ascend-sglang-drop-enable-dp-attention

> **STATUS 2026-12-17: OBSERVED FIXED IN THE NIGHTLY. The job is green for the second night on #9189. Still superseded: do not open a PR from this branch. Not rebased, not pushed.**
> - `nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend` passed in the 2026-12-16 17:06 UTC wave: run [49854741360](https://github.com/verl-project/verl/actions/runs/49854741360), job [153623298675](https://github.com/verl-project/verl/actions/runs/49854741360/job/153623298675), `main` `fa48fb09`, pod `10.0.11.33`, driver `26.1.3`, `sglang 1.0.0`: no `enable_dp_attention` in the log, `use_fused_kernels: False`, 15/15 steps, all five checks passed (log lines 6991–6999: throughput +50.28%, step time 321.85 s against 481.81 s, rewards 0.339062 against 0.351563, probs_diff +1.33%, memory 37.03 against 36.93 GB).
> - It was green the night before as well ([49598391575](https://github.com/verl-project/verl/actions/runs/49598391575), job [152734578403](https://github.com/verl-project/verl/actions/runs/49598391575/job/152734578403), `main` `91b5caeb`; conclusion only, log not read; no report covered the 2026-12-15 waves).
> - Left for a human, unchanged: delete the branch (`a508ac86`), or trim it to `examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh:176`, which is still the only occurrence on `main` `fa48fb09` and is run by no CI job.

> **STATUS 2026-12-16: SUPERSEDED UPSTREAM for the nightly script. Do not open a PR from this branch as it stands. Not rebased, not pushed.**
> - Failed a sixth recorded night in the 2026-12-14 17:09 UTC wave (no run carried the 2026-12-15 label): run [49344081505](https://github.com/verl-project/verl/actions/runs/49344081505), job [151847007636](https://github.com/verl-project/verl/actions/runs/49344081505/job/151847007636), `main` `6e278ed7`, pod `10.0.0.43`, driver `26.1.3`, CANN 9.1.0, sglang 1.0.0: same `TypeError: Unexpected keyword argument 'enable_dp_attention'` at `async_sglang_server.py:471` (log lines 5627–5630), training step exited 0, `check_npu.py` exit 1 on `ValueError: 日志中无有效step` (log lines 5688–5701).
> - [#9189](https://github.com/verl-project/verl/pull/9189) **merged** 2026-12-15 12:34 UTC (`d1307cae`, by `wucong25`). On `origin/main` `91b5caeb` the nightly script has `set -exo pipefail` (line 2), no `enable_dp_attention` override and `use_fused_kernels=False`. The failure this branch was prepared for is fixed on `main`.
> - What #9189 does not cover: `examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh:176` still passes `enable_dp_attention=False`. It is the last occurrence under `tests/`, `examples/` and `.github/` (`git grep` on `91b5caeb`), and no CI job runs it. Left for a human: delete this branch, or trim it to that one example line if that cleanup is wanted on its own.
> - Open [#9267](https://github.com/verl-project/verl/pull/9267) is an earlier split-out of the same three script changes by the same author, without `use_fused_kernels=False`. All three of its hunks are on `main` since #9189.
> - The branch stays on the fork at `a508ac86`.

> **STATUS 2026-12-14 (second run of the day): unchanged, on hold, not rebased, not pushed.**
> - `origin/main` is now `6e278ed7`; `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh` on it still has `set -x` at line 2, the `enable_dp_attention=False` override at line 184 and `| tee` without `pipefail` at line 243, so the job keeps failing on this signature.
> - [#9189](https://github.com/verl-project/verl/pull/9189) is still open (head `b82c3471`) and blocked twice: `license/cla` is pending (Contributor License Agreement is not signed yet) and its `pre-commit (3.12)` check is failing ([151508665582](https://github.com/verl-project/verl/actions/runs/49231495669/job/151508665582); cause not read).
> - No counter moved by this second run. The branch stays on the fork at `a508ac86`.

> **STATUS 2026-12-14 (first run of the day): on hold, not rebased, not pushed. Still failing, day 5. Open upstream PR #9189 still fixes this
> in the nightly script. Do not open a PR from this branch while #9189 is open.**
> - Failed a fifth night in the 2026-12-13 17:08 UTC wave: run
>   [49138466646](https://github.com/verl-project/verl/actions/runs/49138466646), job
>   [151157612124](https://github.com/verl-project/verl/actions/runs/49138466646/job/151157612124), `main` `9cd40aac`,
>   pod `10.0.1.86`, driver `26.1.3`, CANN 9.1.0, sglang 1.0.0: same `TypeError: Unexpected keyword argument
>   'enable_dp_attention'`, now at `async_sglang_server.py:471` (moved from 464 by #9153; log lines 5557-5613), then
>   `check_npu.py` `ValueError: 日志中无有效step` (log lines 5672-5709).
> - **Upstream PR [#9189](https://github.com/verl-project/verl/pull/9189)** (updated 2026-12-14 07:11 UTC, head
>   `b82c3471`, not a draft, still open; `cla-assistant` reports the CLA as not signed since 07:00 UTC) keeps dropping
>   `+actor_rollout_ref.rollout.engine_kwargs.sglang.enable_dp_attention=False` from the script.
> - `origin/main` moved to `10a69d39` after the waves; the branch stays on the fork at `a508ac86` (on `bb7ae42a`).
> - After #9189 lands, expect this job to hit the same `DriverConfig._active` crash as the two quick-start SGLang jobs
>   unless `use_fused_kernels=False` is kept: the script's resolved config has `use_fused_kernels: True`. #9189 sets it
>   to False; [`ci-fix/ascend-lce-triton-driver-config`](https://github.com/lxb007981/verl/tree/ci-fix/ascend-lce-triton-driver-config)
>   fixes the underlying guard.
> - One file in this branch is still not covered by #9189: `examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh:176`
>   still carries `enable_dp_attention=False`. If #9189 merges, delete this branch (or trim it to the example script only
>   if a human wants that standalone cleanup). If #9189 is closed without merging, un-hold and rebase this branch.

> **STATUS 2026-12-12: on hold, not rebased, not pushed. Open upstream PR #9189 now fixes this failure in the nightly
> script (with 16-NPU validation). Do not open a PR from this branch while #9189 is open.**
> - `origin/main` did not move since 2026-12-11 (still `bb7ae42a`), so the branch stays on the fork at `a508ac86`.
> - Failed a third night in the 2026-12-11 17:09 UTC wave: run
>   [48833035618](https://github.com/verl-project/verl/actions/runs/48833035618), job
>   [150152276716](https://github.com/verl-project/verl/actions/runs/48833035618/job/150152276716), `main` `bb7ae42a`,
>   pod `10.0.2.173`, driver `26.1.3`, CANN 9.1.0, sglang 1.0.0: same `TypeError: Unexpected keyword argument
>   'enable_dp_attention'` at `async_sglang_server.py:464` (log lines 5545, 5555-5611), then `check_npu.py`
>   `ValueError: 日志中无有效step` (log lines 5671-5708).
> - **Upstream PR [#9189](https://github.com/verl-project/verl/pull/9189)** (updated 2026-12-11 12:40 UTC, head
>   `eb71217c`, not a draft) expanded to restore all three Ascend SGLang nightly scripts. In
>   `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh`, it drops
>   `+actor_rollout_ref.rollout.engine_kwargs.sglang.enable_dp_attention=False`, deletes the obsolete `sed` block, adds
>   `set -exo pipefail`, sets `device=npu`, and sets `use_fused_kernels=False`. Its author reports all 15 DAPO steps
>   passing all five checks against the existing A3 baseline on 16 NPUs.
> - One file in this branch is not covered by #9189: `examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh:176`
>   still carries `enable_dp_attention=False`. If #9189 merges, delete this branch (or trim it to the example script only
>   if a human wants that standalone cleanup). If #9189 is closed without merging, un-hold and rebase this branch.

> **STATUS 2026-12-11: rebased and re-pushed, second failing night. Not run on an NPU. No PR was opened.**
> - Commit `a508ac86` on `origin/main` `bb7ae42a` (was `0d5d88c2` on `8ab98b9b`). One commit, two files, two lines
>   removed; `git range-diff` against the old commit reports an identical patch.
> - Failed again in the 2026-12-10 17:09 UTC wave: run 48601127200, job 149347604020, `main` `9326c6ee`, same
>   traceback at the same line. Both scripts are unchanged on `main` since.
> - The job will still fail after this change alone. The next blocker is the SGLang device resolution that #9153
>   (still open on 2026-12-11) fixes: `RuntimeError: SGLang only supports sm75 and above.` That is an expectation
>   from the shared code path, not an observation on this job.

- **Branch:** `ci-fix/ascend-sglang-drop-enable-dp-attention` (one commit, `a508ac86`, on `origin/main` `bb7ae42a`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-sglang-drop-enable-dp-attention
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-sglang-drop-enable-dp-attention
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-sglang-drop-enable-dp-attention.body.md` (no PR opened)
- **PR title:** `[ci] fix: drop SGLang's removed enable_dp_attention flag from the Ascend Megatron+SGLang scripts`
- **Prepared:** 2026-12-10 (covering the 2026-12-09 17:08 / 18:05 / 19:08 UTC waves)
- **Re-pushed:** 2026-12-11 (covering the 2026-12-10 17:09 / 18:05 / 19:10 UTC waves), `git push --force-with-lease`
- **Not run on NPU.** Validation is log analysis plus the CPU checks below.
- **Verdict of the failure:** `VERL_BUG` in verl CI scripts.

## Target job / run

- Job: `nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend` (17:08 UTC wave, SGLang 1.0.0 image, script
  `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh`, 16 NPUs, 15 steps)
- **Failing:** run 48357887956, job 148496042399 (2026-12-09 17:08 UTC, `main` `24385f9d`, pod `10.0.3.38`, driver
  `26.1.3`) — https://github.com/verl-project/verl/actions/runs/48357887956/job/148496042399
- Log: `data/2026-12-10/logs/r48357887956_148496042399_nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend.log`
- **Failing again:** run 48601127200, job 149347604020 (2026-12-10 17:09 UTC, `main` `9326c6ee`, pod `10.0.1.60`, driver
  `26.0.rc3`, CANN 9.1.0) — https://github.com/verl-project/verl/actions/runs/48601127200/job/149347604020
- Log: `data/2026-12-11/logs/r48601127200_149347604020_nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend.log`

## Signature

`nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend::typeerror-unexpected-keyword-argument-enable-dp-attention-at-server-args`
(new on 2026-12-10). It fires before the `SyntaxError` signature that `ci-fix/ascend-sglang-unquant-sed-guard` was
prepared for, and before the `sm75` device failure that #9153 fixes.

## Root cause

Line 184 of the nightly script adds `+actor_rollout_ref.rollout.engine_kwargs.sglang.enable_dp_attention=False`.
`SGLangHttpServer.launch_server` passes `engine_kwargs.sglang.*` unchanged into `ServerArgs(**args)`
(`verl/workers/rollout/sglang/async_sglang_server.py:464`). SGLang 1.0.0 no longer has that field:

- `python/sglang/srt/server_args.py` at tag `v1.0.0`, `resolved_dict()` docstring: "One addition:
  `enable_dp_attention`, no longer a field, reports whether an attention-DP width was configured".
- `python/sglang/srt/arg_groups/parallel_hook.py`, `handle_data_parallelism`: attention data parallelism is
  `--attn-dp-size`.

#9134 (`24385f9d`, 2026-12-09 13:13 UTC) moved `Dockerfile.ascend.sglang_9.1.0_a2` and `_a3` from `v0.5.20` to
`v1.0.0`. All three waves checked out `24385f9d`; `pip list` prints `sglang 1.0.0`. verl had pinned `sglang==1.0.0`
since #9078, so the script was already incompatible with the pinned version; the image caught up last night.

The scripts pass `False` with `data_parallel_size=1`, the old default, so the argument did nothing. The same line is
in `examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh:176`.

## Evidence

- Launch overrides carry the argument (log:725, 729).
- First traceback, log:5506-5563, the innermost frames:

```
File "/__w/verl/verl/verl/workers/rollout/sglang/async_sglang_server.py", line 464, in launch_server
    server_args = ServerArgs(**args)
TypeError: Unexpected keyword argument 'enable_dp_attention'
```

- `RayTaskError(TypeError): ray::SGLangHttpServer.launch_server()`, then the outer `RayTaskError(TypeError)` for
  `TaskRunnerV1.run()`. The actor is `pid=29948`, `ip=10.0.3.38`.
- No step ran. `check_npu.py` fails with `ValueError: 日志中无有效step` (log:5629), `RuntimeError: 执行校验失败`
  (log:5636), exit code 1 (log:5638).
- The `sed` block at the top of the script ran at log:663-666 and no `SyntaxError` followed: on SGLang 1.0.0 its
  targets are gone (see the sed-guard record).

Second night, 2026-12-10 17:09 UTC wave (job 149347604020):

- Same overrides, the argument still among them (log:5550).
- Same traceback (log:5564-5620): `async_sglang_server.py:464`, `TypeError: Unexpected keyword argument
  'enable_dp_attention'`. `RayTaskError(TypeError)` for `SGLangHttpServer.launch_server()` (pid 30385,
  ip 10.0.1.60), then for `LLMServerManager.init_hybrid_pool()`.
- No step ran; `check_npu.py` fails with `ValueError: 日志中无有效step` (log:5686), exit code 1 (log:5717). The job
  lasted 6 min 34 s (17:16:38 to 17:23:12 UTC).
- The `sed` block ran again at log:664-666 without a `SyntaxError`.

## Checks run (CPU runner)

2026-12-11, on the rebased commit `a508ac86` (`main` `bb7ae42a`):

```bash
git range-diff 8ab98b9b..lxb/<branch> origin/main..HEAD   # 0d5d88c2 = a508ac86 (identical patch)
bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh   # clean
bash -n examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh              # clean
python tests/special_sanity/check_pr_title.py        # PR_TITLE set to the title above: valid
git grep -n enable_dp_attention                     # two docs only (en/zh Ascend quick_start.rst)
```

2026-12-10, on `0d5d88c2` (the same patch):

```bash
bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh   # clean
bash -n examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh              # clean
python tests/special_sanity/check_pr_title.py        # PR_TITLE set to the title above: valid
git grep -n enable_dp_attention                     # two docs only (en/zh Ascend quick_start.rst)
```

SGLang sources were read through `gh api` at tag `v1.0.0`: `server_args.py`, `arg_groups/serving_hook.py`,
`arg_groups/parallel_hook.py`, `utils/device.py`, `model_executor/model_runner.py`,
`model_executor/model_runner_components/load_model_utils.py`, `hardware_backend/npu/utils.py`.

**Not run:** `pre-commit run --all-files` and `pytest` (neither is installed on the runner, no torch either), the
Hydra parsing of the edited `ROLLOUT_CONFIG` block, anything on an NPU.

## Upstream check

- `gh search prs --repo verl-project/verl "enable_dp_attention"`: #7784 is the only open hit (September 2026,
  "require DP attention for rollout DP"). Its files are the rollout config, a config test,
  `docs/examples/config.rst`, `docs/ascend_tutorial/zh/feature_support/ascend_backend_features.md` and
  `docs/ascend_tutorial/zh/get_start/quick_start.rst`. It does not touch these two scripts; it is where the docs'
  `enable_dp_attention=True` may get its replacement.
- Open PRs with `sglang` and `ascend` in the title: only #9153, which changes `async_sglang_server.py` (device and
  attention-backend defaults) and `e2e_ppo_trainer_megatron_sglang_ascend.yml`. It does not remove the argument.
- File lists of the six open PRs that match `nightly_ci_ascend` (#9028, #8068, #9155, #8670, #8328, #8057), read with
  `gh pr view --json files`: none changes either script.

Re-checked 2026-12-11:

- `gh search prs --repo verl-project/verl "enable_dp_attention"`: #7784 is still the only open hit. The other results
  are closed or merged (#8871, #8846, #8850, #6337, #6899, #4645).
- `gh search issues --repo verl-project/verl "enable_dp_attention"`: one open hit, #1611 (May 2025, a CUDA illegal
  memory access in the SGLang async rollout), unrelated.
- #9153 is still open (not a draft, last updated 2026-12-10 12:26 UTC, head `b76e2624`). Its diff was read today: in
  `launch_server` it sets `engine_kwargs["device"] = "npu"` when unset on NPU and defaults `attention_backend` to
  `ascend`. It does not filter unknown keys before `ServerArgs(**args)`, so it does not cover this fix.
- New since 2026-12-10: #9189 (open, opened 2026-12-11 07:31 UTC, same author as #9153) adds
  `tests/special_npu/quick_start/run_qwen3_5_2b_megatron_sglang_ascend.sh` and edits
  `.github/workflows/nightly_ascend.yml` to run that case in the Megatron+SGLang quick-start job. It does not touch
  either script of this branch.
- Both lines are still on `origin/main` `bb7ae42a` (`run_grpo_qwen3_30b_megatron_sglang_npu.sh:184`,
  `run_qwen3_30b_a3b_megatron.sh:176`), and `tests/special_npu/nightly_ci_ascend/` has no change between `24385f9d`
  and `bb7ae42a`.

## Not addressed

- `docs/ascend_tutorial/{en,zh}/get_start/quick_start.rst` document `enable_dp_attention=True`. SGLang 1.0.0 rejects
  it the same way. The migration to `attn_dp_size` needs a decision on how `rollout.data_parallel_size` maps onto
  SGLang 1.0.0.
- The `sed` workaround for sgl-project/sglang#26032 at the top of the nightly script is obsolete on the 1.0.0 image
  and still edits a file by line number.
- The training step is recorded `success` on GitHub because the script pipes the trainer into `tee` without
  `pipefail`; only the checking-script step fails.
