> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.

### What does this PR do?

Removes one SGLang argument that SGLang 1.0.0 no longer accepts from two Ascend scripts, so that
`nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend` gets past `ServerArgs(**args)`.

Since the 2026-12-09 waves the job dies while launching its first SGLang server, before any training step. It has
done so on two nights:

```
File "/__w/verl/verl/verl/workers/rollout/sglang/async_sglang_server.py", line 464, in launch_server
    server_args = ServerArgs(**args)
TypeError: Unexpected keyword argument 'enable_dp_attention'
```

Job [148496042399](https://github.com/verl-project/verl/actions/runs/48357887956/job/148496042399)
(run 2026-12-09 17:08 UTC, `main` `24385f9d`, pod `10.0.3.38`, driver `26.1.3`). The `SGLangHttpServer` actors die
in `launch_server`; the driver raises `RayTaskError(TypeError)` (log lines 5506-5563). No step runs, so the
checking-script step then fails with `ValueError: 日志中无有效step` (log lines 5629-5638).

Job [149347604020](https://github.com/verl-project/verl/actions/runs/48601127200/job/149347604020)
(run 2026-12-10 17:09 UTC, `main` `9326c6ee`, pod `10.0.1.60`, driver `26.0.rc3`): the same traceback at the same
line (log lines 5564-5620) and the same checking-script failure (log lines 5680-5717). Neither script changed on
`main` between the two nights.

**Cause.** Line 184 of `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh` adds
`+actor_rollout_ref.rollout.engine_kwargs.sglang.enable_dp_attention=False`, and verl passes `engine_kwargs.sglang.*`
straight into `ServerArgs`. SGLang 1.0.0 dropped that field: in `python/sglang/srt/server_args.py` at tag `v1.0.0`,
`resolved_dict()` documents "`enable_dp_attention`, no longer a field", and attention data parallelism is configured
with `--attn-dp-size` (`arg_groups/parallel_hook.py`, `handle_data_parallelism`). #9134 (`24385f9d`) moved both Ascend
SGLang images from v0.5.20 to v1.0.0; the 2026-12-09 waves were the first on that image (`pip list` prints `sglang 1.0.0`).

**Change.** Delete the line from the nightly script and from
`examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh`, which carries the same line. Both scripts set
`data_parallel_size=1` and pass `False`, which was the old default, so the argument was a no-op before and dropping it
changes nothing on older SGLang versions.

**This does not turn the job green by itself.** With the argument gone, the server reaches the SGLang device
resolution that the two quick-start SGLang jobs failed on in the same night's waves
([148537794914](https://github.com/verl-project/verl/actions/runs/48369580116/job/148537794914),
[148537794930](https://github.com/verl-project/verl/actions/runs/48369580116/job/148537794930), and again the next
night: [149386314274](https://github.com/verl-project/verl/actions/runs/48611928622/job/149386314274),
[149386314570](https://github.com/verl-project/verl/actions/runs/48611928622/job/149386314570)):
`RuntimeError: SGLang only supports sm75 and above.` #9153 (open) fixes that by defaulting `device` to `npu`. That
failure has not been observed on this job; it is expected from the shared code path.

**Why this is not duplicating an existing PR.** Open PRs matching `enable_dp_attention`: only #7784 (September 2026,
"require DP attention for rollout DP"). Its file list has the rollout config and
`docs/ascend_tutorial/zh/get_start/quick_start.rst`, not these two scripts; whatever replaces `enable_dp_attention` in
the docs may belong there. The open PRs with `sglang` and `ascend` in their title that change Ascend CI are #9153 and
#9189. #9153 changes `.github/workflows/e2e_ppo_trainer_megatron_sglang_ascend.yml` and
`verl/workers/rollout/sglang/async_sglang_server.py` (it defaults `device` to `npu` on NPU and does not filter unknown
keywords); #9189 adds a new quick-start script and edits `nightly_ascend.yml`. Neither changes these two scripts.
I also read the file lists of the seven open PRs that match `nightly_ci_ascend` (#9172, #9028, #8068, #9155, #8670,
#8328, #8057): none changes either script. Query links are in the checklist below. All of these were re-checked on
2026-12-11.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:pr is:open enable_dp_attention](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+enable_dp_attention),
  [is:pr is:open sglang ascend in:title](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+sglang+ascend+in%3Atitle),
  [is:pr is:open nightly_ci_ascend](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+nightly_ci_ascend).
  Neither script is changed by an open PR. Not a duplicate of #9153, which fixes a different failure on the same path.
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[ci] fix: drop SGLang's removed enable_dp_attention flag from the Ascend Megatron+SGLang scripts`
  - No API change, so no `[BREAKING]`.

### Test

**No NPU validation.** Nothing here was run on an NPU or inside the SGLang 1.0.0 image. The evidence is the nightly
job's log and the SGLang `v1.0.0` source read through the GitHub API.

Run on a CPU runner on 2026-12-11, on this branch (commit `a508ac86`, one commit on `main` `bb7ae42a`; `git range-diff`
against the first version of the commit, `0d5d88c2`, reports an identical patch):

```bash
bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh   # clean
bash -n examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh              # clean
python tests/special_sanity/check_pr_title.py        # with PR_TITLE set to the title above: valid
git grep -n enable_dp_attention                     # only the two docs named below
``

**Not run:** `pre-commit run --all-files` (not installed on the runner), the Hydra override parsing of the edited
`ROLLOUT_CONFIG` block (no `hydra`/`omegaconf` on the runner), and anything on an NPU. The hook list has no shell
linter; the scripts were checked with `bash -n` only.

**The NPU check is the nightly job itself:** `nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend` (17:08 UTC wave of
`.github/workflows/nightly_ascend.yml`). What to look for in its log after this change: no
`TypeError: Unexpected keyword argument 'enable_dp_attention'`. Until #9153 or an equivalent lands, expect the
servers to die instead with `SGLang only supports sm75 and above.`. Read the step's log, not only its conclusion: the
script pipes the trainer into `tee` without `pipefail`.

**Not established.**

- Whether anything else in this job breaks on SGLang 1.0.0 after these two points. The job has not run a step on that
  image yet.
- Whether the `sed` block at the top of the nightly script (a "temporary fix" for sgl-project/sglang#26032, written
  against v0.5.10) is still needed. It is left untouched. Read from the `v1.0.0` source, not executed: its two
  substitution patterns no longer match anything, and its line-number comment-out (`314,318`) now lands on five rows
  of `_BF16_SPLITK_TUNED_TACTICS`, a bf16 GEMM tuning table that belongs to the ROCm gfx95/gfx115 path. Commenting
  out whole rows of that dict is syntactically harmless.

AI assistance: this branch and this description were prepared by an automated CI-triage agent (Claude) from job logs
and upstream sources. No human has reviewed the changed lines, and nothing was run on an NPU.

### API and Usage Example

No API or config change. `engine_kwargs.sglang.*` is still passed through to `ServerArgs` unchanged.

### Design & Code Changes

- `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh`: one line removed from
  `ROLLOUT_CONFIG`.
- `examples/ascend_extras/grpo_trainer/run_qwen3_30b_a3b_megatron.sh`: the same line removed.

Seen while tracing this, not addressed:

- `docs/ascend_tutorial/en/get_start/quick_start.rst` and the `zh` copy tell users to pass
  `engine_kwargs.sglang.enable_dp_attention=True`. SGLang 1.0.0 rejects that with the same `TypeError`. Moving the
  recipe to `attn_dp_size` needs a decision about how verl's `rollout.data_parallel_size` maps onto SGLang 1.0.0, which
  I could not validate, so the docs are left for the maintainers.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff-on-failure --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to the [CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: ...
- [ ] Once your PR is ready for CI, send a message in the [`ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in the [`verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8g-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try the [Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
