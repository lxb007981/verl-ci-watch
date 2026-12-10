# Pending fix branch — ci-fix/ascend-sglang-drop-enable-dp-attention

> **STATUS 2026-12-10: prepared and pushed. Not run on an NPU. No PR was opened.**
> - Commit `0d5d88c2` on `origin/main` `8ab98b9b`, one commit, two files: two lines removed.
> - The job will still fail after this change alone. The next blocker is the SGLang device resolution that #9153
>   (open) fixes: `RuntimeError: SGLang only supports sm75 and above.` That is an expectation from the shared code
>   path, not an observation on this job.

- **Branch:** `ci-fix/ascend-sglang-drop-enable-dp-attention` (one commit, `0d5d88c2`, on `origin/main` `8ab98b9b`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-sglang-drop-enable-dp-attention
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-sglang-drop-enable-dp-attention
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-sglang-drop-enable-dp-attention.body.md` (no PR opened)
- **PR title:** `[ci] fix: drop SGLang's removed enable_dp_attention flag from the Ascend Megatron+SGLang scripts`
- **Prepared:** 2026-12-10 (covering the 2026-12-09 17:08 / 18:05 / 19:08 UTC waves)
- **Not run on NPU.** Validation is log analysis plus the CPU checks below.
- **Verdict of the failure:** `VERL_BUG` in verl CI scripts.

## Target job / run

- Job: `nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend` (17:08 UTC wave, SGLang 1.0.0 image, script
  `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh`, 16 NPUs, 15 steps)
- **Failing:** run 48357887956, job 148496042399 (2026-12-09 17:08 UTC, `main` `24385f9d`, pod `10.0.3.38`, driver
  `26.1.3`) — https://github.com/verl-project/verl/actions/runs/48357887956/job/148496042399
- Log: `data/2026-12-10/logs/r48357887956_148496042399_nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend.log`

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

## Checks run (CPU runner, 2026-12-10, commit `0d5d88c2`)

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

## Not addressed

- `docs/ascend_tutorial/{en,zh}/get_start/quick_start.rst` document `enable_dp_attention=True`. SGLang 1.0.0 rejects
  it the same way. The migration to `attn_dp_size` needs a decision on how `rollout.data_parallel_size` maps onto
  SGLang 1.0.0.
- The `sed` workaround for sgl-project/sglang#26032 at the top of the nightly script is obsolete on the 1.0.0 image
  and still edits a file by line number.
- The training step is recorded `success` on GitHub because the script pipes the trainer into `tee` without
  `pipefail`; only the checking-script step fails.
