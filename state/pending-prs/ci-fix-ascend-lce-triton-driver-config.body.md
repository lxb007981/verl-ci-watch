> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.
>
> **Read first.** #9189 (merged 2026-12-15, `d1307cae`) now sets `actor_rollout_ref.model.use_fused_kernels=False` in all four Ascend SGLang nightly scripts, so the nightly no longer runs the code this change fixes. This is a fix for the default configuration on the Triton stack verl pins, not a way to unblock a red job. The alternatives are to move the SGLang image and `requirements-npu.txt` to `triton-ascend==3.6.0.post2` (the description of #9267 names that as the plan), or to keep the fused kernels off in those scripts. Whether this PR is still wanted is the reviewer's call.

### What does this PR do?

Fixes an `AttributeError` in the Ascend Triton fused linear cross-entropy driver guard. `_ensure_ascend_triton_driver` in `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py:115` reads `triton.runtime.driver._active` outside its `try` block (introduced by #8888; on the default path since #8926 turned `use_fused_kernels` on). Upstream Triton 3.5+ keeps the selected driver in `_active`. `triton-ascend==3.2.2`, which `requirements-npu.txt:23` pins and which the CANN 9.1.0 SGLang A3 image installs next to `triton 3.5.0`, has no `_active`: its `DriverConfig.__init__` binds a public `active` to a lazy default.

```
File "/__w/verl/verl/verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py", line 115, in _ensure_ascend_triton_driver
    if _triton_driver is None or _triton_driver._active is not None:
                                 ^^^^^^^^^^^^^^^^^^^^^^
AttributeError: 'DriverConfig' object has no attribute '_active'. Did you mean: 'active'?
```

Last seen in the nightly on `main` `6e278ed7` (2026-12-14 18:05 UTC wave, run [49355893597](https://github.com/verl-project/verl/actions/runs/49355893597)), on both quick-start jobs at the first log-prob pass of step 1, after all four SGLang servers came up and the GSM8K validation finished:

- `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` ([151889478752](https://github.com/verl-project/verl/actions/runs/49355893597/job/151889478752)): all 8 ranks, `engine/fsdp/transformer_impl.py:1442` -> `models/fused_kernel.py:144` -> `fused_lm_head.py:455` -> `:413` -> `:377` -> `lce_asc.py:632` -> `:135` -> `:115`, training step exit code 1.
- `quick_start_qwen3_0_6b_megatron_sglang_ascend` ([151889479343](https://github.com/verl-project/verl/actions/runs/49355893597/job/151889479343)): the last-pipeline-stage ranks (PP=2 / TP=2), `megatron/core/models/gpt/gpt_model.py:691` -> `model_forward_fused.py:204` -> `:160` -> `fused_lm_head.py:377` -> `lce_asc.py:632` -> `:135` -> `:115`, training step exit code 1.

The same crash on the FSDP2 job on 2026-12-01, 2026-12-02 and 2026-12-13 ([142870188844](https://github.com/verl-project/verl/actions/runs/46711019642/job/142870188844), [143656591543](https://github.com/verl-project/verl/actions/runs/46935676387/job/143656591543), [151177166120](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166120)) and on the Megatron job on 2026-12-13 ([151177166192](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166192)).

The vLLM A3 image is not affected: it reinstalls `triton-ascend==3.6.0.post2` after `requirements-npu.txt` (`docker/ascend/Dockerfile.ascend_9.2.1_a3`, lines 84-87), where `_active` exists. The PPO nightly job on that image ran the same night with the same default (`use_fused_kernels: True`, `impl_backend: auto`) through 15/15 steps ([151847008986](https://github.com/verl-project/verl/actions/runs/49344081505/job/151847008986)).

`lce_asc.py:115` is unchanged on `main` `91b5caeb`, and `_ensure_ascend_triton_driver` is still the only code under `verl/` and `tests/` that reads Triton's driver selection.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:pr is:open "linear cross entropy" in:title](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+%22linear+cross+entropy%22+in%3Atitle),
  [is:open DriverConfig](https://github.com/verl-project/verl/issues?q=is%3Aopen+DriverConfig),
  [is:open lce_asc](https://github.com/verl-project/verl/issues?q=is%3Aopen+lce_asc).
  Why this is not a duplicate (checked 2026-12-16): no open PR changes `_ensure_ascend_triton_driver`. #9189 (merged) works around the crash in the nightly scripts with `use_fused_kernels=False` and does not touch `lce_asc.py`. #9267 (open) edits the 30B nightly script only and leaves this issue to an image upgrade. #9002 (open) edits `lce_asc.py` only inside `efficient_entropy_backward` (from line 1222 on).
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[hardware, training_utils] fix: accept the triton-ascend 3.2 driver config in the Ascend LCE kernel`
  - No API change, so no `[BREAKING]`.

### Test

**Nothing was run on NPU, and this fix is not validated on NPU.** Validation is log analysis plus CPU-only checks of `_ensure_ascend_triton_driver` against stand-ins for the two `DriverConfig` layouts. No Triton kernel was compiled or executed.

On commit `55101a68` (rebased onto `origin/main` `91b5caeb` on 2026-12-16; `git range-diff` reports a patch identical to every earlier head). Commands as run from the repository root with `python3 -I`:

- `python3 -m py_compile verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py` — clean.
- `git diff --check origin/main...HEAD` — clean.
- `python3 tests/special_sanity/check_license.py --directories tests/utils/kernel/linear_cross_entropy verl/workers/kernel/linear_cross_entropy/triton` — clean (8 files).
- `python3 tests/special_sanity/check_import_boundaries.py --directory verl --check-unused-whitelist` — passed across 330 files (12/12 whitelist rules exercised).
- `_ensure_ascend_triton_driver`, cut out of each revision with `ast` and run under Python 3.14.4 (stdlib only; the triage runner has no `torch`, `pytest` or Triton) against six stand-in driver layouts. On `origin/main` `91b5caeb` both triton-ascend 3.2 layouts raise `AttributeError: ... has no attribute '_active'` and the other four behave as before. On `55101a68` all six return, and on the four layouts that do not use the 3.2 `DriverConfig` it selects exactly what `main` selects.

**Not run on `55101a68`:** `pytest`, `ruff`, `mypy`, `pre-commit run --all-files`, the `cpu_unit_tests` workflow, and anything on NPU. The same patch passed `tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py` **6/6** under `pytest` on CPU on 2026-12-05 (`562baac9`; with `main`'s `lce_asc.py`: 1 failed, 5 passed).

**How to verify on NPU.** After #9189 no nightly job exercises this path. On an A3 host with the CANN 9.1.0 SGLang image and this branch checked out, turn the default back on for one step:

```bash
SAVE_FREQ=-1 TOTAL_TRAINING_STEPS=1 bash tests/special_npu/quick_start/run_qwen3_0_6b_fsdp2_sglang_ascend.sh actor_rollout_ref.model.use_fused_kernels=True
```

It should get past the first log-prob pass and log `1/1`. On `main` without this change the same command is expected to raise the `AttributeError` above, as the nightly did on 2026-12-13 and 2026-12-14. The trailing override is expected to win over the script's `use_fused_kernels=False` because the script ends in `"$@"`. Neither run was made.

**What this change does not establish:** It removes the crash at the driver guard only. Whether the `lce_asc` Triton kernels compile and run end-to-end on `triton 3.5.0` / `triton-ascend 3.2.2` / `torch_npu 2.10.0.post6` has never been observed: every run on that image stopped at this line. If a kernel-compilation failure follows, the remaining option is the `triton-ascend==3.6.0.post2` upgrade.

### API and Usage Example

No API change.

### Design & Code Changes

- `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py`, `_ensure_ascend_triton_driver`:
  - Return early when Triton is absent (unchanged behaviour).
  - Read `_active` where it exists (unchanged behaviour on upstream Triton 3.5+ / `triton-ascend` 3.6+).
  - Otherwise read `active`, which on `triton-ascend` 3.2.x is already bound to a lazy default in `__init__` (and whose backend discovery skips `nvidia` and `amd`, resolving only to Ascend). Leaving `active` untouched where `_active` exists preserves the bypass of default driver selection on newer layouts.
- `tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py`: six CPU tests with stand-ins for both `DriverConfig` layouts, matching the `tests/**/test_*_on_cpu.py` pattern that `cpu_unit_tests.yml` collects.

AI assistance: this branch, its test, and this description were prepared by an automated CI-triage agent from job logs and upstream sources. No human has reviewed the changed lines yet, and nothing here was run on NPU.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff-on-failure --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to [the CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: ...
- [ ] Once your PR is ready for CI, send a message in [the `ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in [the `verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8g-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try the [Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
