> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.

### What does this PR do?

Fixes an `AttributeError` in the Ascend Triton fused linear cross-entropy driver guard that currently fails both Ascend SGLang quick-start nightly jobs (`quick_start_qwen3_0_6b_fsdp2_sglang_ascend` and `quick_start_qwen3_0_6b_megatron_sglang_ascend`) on the first log-prob computation of training step 1.

`_ensure_ascend_triton_driver` in `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py:115` reads `triton.runtime.driver._active` outside its `try` block (introduced by #8888, reached by default after #8926 enabled `use_fused_kernels=True`). Upstream Triton 3.5+ keeps the selected driver in `_active`, whereas `triton-ascend==3.2.2` (pinned in `requirements-npu.txt:23` and installed in the CANN 9.1.0 SGLang A3 image alongside `triton 3.5.0`) sets a public `active` bound to a lazy default in `__init__` and has no `_active` attribute:

```
File "/__w/verl/verl/verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py", line 115, in _ensure_ascend_triton_driver
    if _triton_driver is None or _triton_driver._active is not None:
                                 ^^^^^^^^^^^^^^^^^^^^^^
AttributeError: 'DriverConfig' object has no attribute '_active'. Did you mean: 'active'?
```

After #9153 (`5cae9ee9`) fixed SGLang's Ascend device default, both SGLang quick-start jobs in the 2026-12-13 18:05 UTC wave (`main` `9cd40aac`, run [49144592378](https://github.com/verl-project/verl/actions/runs/49144592378), CANN 9.1.0, `sglang 1.0.0`, `torch_npu 2.10.0.post6`, `triton 3.5.0`, `triton_ascend 3.2.2`) launched all 4 SGLang servers, completed initial GSM8K validation (1,319 prompts, 0 failures), generated step 1 rollouts, and then crashed in `WorkerDict.actor_rollout_ref_compute_log_prob()`:

- `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` ([151177166120](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166120)): all 8 ranks (`engine/fsdp/transformer_impl.py:1442` -> `models/fused_kernel.py:144` -> `fused_lm_head.py:448` -> `lce_asc.py:632` -> `:135` -> `:115`), training step exit code 1.
- `quick_start_qwen3_0_6b_megatron_sglang_ascend` ([151177166192](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166192)): all 4 last-pipeline-stage ranks (`engine/megatron/transformer_impl.py:1423` -> `models/model_forward_fused.py:457` -> `:204` -> `:160` -> `fused_lm_head.py:377` -> `lce_asc.py:632` -> `:135` -> `:115`), training step exit code 1.

The same crash was previously seen on `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` on Dec 1–2 ([142870188844](https://github.com/verl-project/verl/actions/runs/46711019642/job/142870188844), [143656591543](https://github.com/verl-project/verl/actions/runs/46935676387/job/143656591543)) before being masked by the SGLang launch/version failures. The vLLM A3 image uses `triton 3.6.0` / `triton_ascend 3.6.0.post2`, where `_active` exists and the same code runs 15/15 steps.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:pr is:open "linear cross entropy" in:title](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+%22linear+cross+entropy%22+in%3Atitle),
  [is:open DriverConfig](https://github.com/verl-project/verl/issues?q=is%3Aopen+DriverConfig),
  [is:open lce_asc](https://github.com/verl-project/verl/issues?q=is%3Aopen+lce_asc).
  Why this is not a duplicate: open PR [#9189](https://github.com/verl-project/verl/pull/9189) works around this in the Ascend SGLang nightly shell scripts by setting `actor_rollout_ref.model.use_fused_kernels=False`, without fixing `lce_asc.py:115`. Open PR [#9002](https://github.com/verl-project/verl/pull/9002) touches `lce_asc.py` only to skip frozen LM-head gradients. No open PR fixes `_ensure_ascend_triton_driver`.
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[hardware, training_utils] fix: accept the triton-ascend 3.2 driver config in the Ascend LCE kernel`
  - No API change, so no `[BREAKING]`.

### Test

**Nothing was run on NPU, and this fix is not validated on NPU.** Validation is log analysis plus CPU-only checks of `_ensure_ascend_triton_driver` against stand-ins for the two `DriverConfig` layouts; no Triton kernel was compiled or executed on NPU hardware.

On commit `d904855a` (rebased onto `origin/main` `6e278ed7` on 2026-12-14; identical patch to earlier `885bd278` / `e4bae91f` / `562baac9` by `git range-diff`). Commands as run from the repository root; the triage ran them with `python3 -I` and absolute paths from outside the checkout:

- `python3 -m py_compile verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py` — clean.
- `git diff --check origin/main...HEAD` — clean.
- `python3 tests/special_sanity/check_license.py --directories tests/utils/kernel/linear_cross_entropy verl/workers/kernel/linear_cross_entropy/triton` — clean.
- `python3 tests/special_sanity/check_import_boundaries.py --directory verl` — passed across 330 files (12/12 whitelist rules exercised).
- `_ensure_ascend_triton_driver`, cut out of each revision with `ast` and run under Python 3.14.4 (stdlib only; the triage runner has no `torch`, `pytest` or Triton) against five stand-in driver layouts: on the triton-ascend 3.2 layout `origin/main` `6e278ed7` raises `AttributeError: ... has no attribute '_active'` and `d904855a` returns without selecting a driver; on the other four layouts (Triton absent; upstream layout with nothing selected, with a driver already selected, and with no active Ascend backend) both revisions behave identically. An earlier run of the same kind against the six cases of `test_lce_asc_triton_driver_on_cpu.py` gave **6/6** on `885bd278` and **5/6** on `origin/main` `10a69d39` (the triton-ascend 3.2 case raises the `AttributeError`).
- Earlier full `pytest` run on the identical patch (`562baac9`, Python 3.14, `torch 2.15.0+cpu`, `pytest 9.2.0`, no Triton): `python -m pytest -q -p no:cacheprovider tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py` — **6 passed** (with `main`'s `lce_asc.py`: **1 failed, 5 passed**). `ruff 0.12.2` check/format, `mypy 1.17.0`, and `validate_structure.py` passed on the identical patch (`c9fcbf66`).

**Not run on `d904855a`:** `pytest`, `ruff`, `mypy`, the full `pre-commit run --all-files`, the `cpu_unit_tests` workflow, and anything on NPU.

**Nightly jobs that should verify this on NPU:** `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` and `quick_start_qwen3_0_6b_megatron_sglang_ascend` in the 18:05 UTC wave of `.github/workflows/nightly_ascend.yml` (with default `use_fused_kernels=True`).

**What this change does not establish:** It removes the crash at the driver guard only. Whether the `lce_asc` Triton kernels compile and run cleanly end-to-end on `triton 3.5.0` / `triton_ascend 3.2.2` / `torch_npu 2.10.0.post6` has not been verified on an A3 NPU. If a later kernel-compilation failure surfaces on `triton-ascend==3.2.2`, either upgrade the SGLang image / `requirements-npu.txt` to `triton-ascend==3.6.0.post2` or disable fused kernels in the scripts (as #9189 does).

### API and Usage Example

No API change.

### Design & Code Changes

- `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py`, `_ensure_ascend_triton_driver`:
  - Return early when Triton is absent (unchanged behaviour).
  - Read `_active` where it exists (unchanged behaviour on upstream Triton 3.5+ / `triton-ascend 3.6+`).
  - Otherwise read `active`, which on `triton-ascend 3.2.x` is already bound to a lazy default in `__init__` (and whose backend discovery skips `nvidia` and `amd`, resolving only to Ascend). Leaving `active` untouched where `_active` exists preserves the bypass of default driver selection on newer layouts.
- `tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py`: six CPU tests with stand-ins for both `DriverConfig` layouts, matching the `tests/**/test_*_on_cpu.py` pattern of `cpu_unit_tests.yml`.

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
