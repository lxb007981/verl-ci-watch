# Pending fix branch — ci-fix/sglang-npu-init-before-server-args

- **Branch:** `ci-fix/sglang-npu-init-before-server-args` (one commit, `0b520f7f`, on `origin/main` `67507893`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/sglang-npu-init-before-server-args
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/sglang-npu-init-before-server-args
- **PR body to reuse:** `state/pending-prs/ci-fix-sglang-npu-init-before-server-args.body.md` (no PR opened)
- **PR title:** `[rollout, sglang] fix: run SGLang's NPU backend init before building ServerArgs`
- **Prepared:** 2026-12-04 (covers the night of 2026-12-02 → 2026-12-03, the 2026-12-03 waves)
- **Not run on NPU.** Validation is log analysis plus the CPU checks listed below.

## Target job / run

- Job: `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` (18:05 UTC wave, image `verl:latest-sglang-a3-ubuntu`,
  script `tests/special_npu/quick_start/run_qwen3_0_6b_fsdp2_sglang_ascend.sh`, 8 NPUs, one training step)
- **Failing:** run 47170006155, job 144480421543 (2026-12-03 18:08 UTC, `main` `67507893`, pod 10.0.2.221, driver
  26.0.rc3) — https://github.com/verl-project/verl/actions/runs/47170006155/job/144480421543. The training step
  failed with exit code 1 at 18:12:02 UTC, four minutes in. The SGLang server actors died while loading the model,
  before any training step (`Training Progress` never appears; `Total training steps: 1` at log line 1592).
- **Control, the night before, on the same image:** run 46935676387, job 143656591543 (2026-12-02 18:07 UTC, `main`
  `45251090`, pod 10.0.5.27, driver 25.5.1) — https://github.com/verl-project/verl/actions/runs/46935676387/job/143656591543.
  There the server came up (`SGLang http server: rollout_mode=<RolloutMode.HYBRID: 'hybrid'>`, its log line 1967) and
  the job failed later, at the first log-prob computation, on the other signature
  (`ci-fix/ascend-lce-triton-driver-config`).

## Signature

`quick_start_qwen3_0_6b_fsdp2_sglang_ascend::typeerror-none-subscript-sglang-device-cuda-at-load-model` (new on
2026-12-04). It fails earlier than, and so masks, the `DriverConfig` signature on the same job.

## Root cause

`VERL_BUG`. A regression from #8978 (`4b10abad`, "reorganize package hierarchy", merged between the two runs).
Two of its changes have to be read together.

**The failure.** In `launch_servers` every SGLang scheduler subprocess dies in `ModelRunner.load_model`, on all
eight TP workers of the job's four servers (log lines 1987-2010 for the first one, 2154-2177 for the last):

```
File "/sglang/python/sglang/srt/model_executor/model_runner.py", line 507, in initialize
    self.load_model()
File "/sglang/python/sglang/srt/model_executor/model_runner.py", line 1082, in load_model
    if torch.cuda.get_device_capability()[0] < 8:
TypeError: 'NoneType' object is not subscriptable
```

Line 1082 is inside `if self.device == "cuda":` (sglang `v0.5.10`, the version in the image). `self.device` is
`server_args.device`, built in the server actor by `ServerArgs(**args)` from a device verl leaves unset. SGLang then
calls `get_device()`, which returns `"cuda"` whenever `torch.cuda.is_available()` is true
(`sglang/srt/server_args.py:952-953`, `sglang/srt/utils/common.py:1815-1818`). On Ascend that call is true only
once `torch_npu.contrib.transfer_to_npu` has been imported: the shim copies `torch.npu.*` over `torch.cuda.*`
(`_patch_cuda`, torch_npu `v2.8.0` `transfer_to_npu.py:335-343`) and wraps
`torch.cuda.get_device_capability` (`:43`). On `torch_npu 2.8.0.post2` that stub warns
`torch.npu.get_device_capability isn't implemented!` and returns `None` (log lines 2152-2153, immediately before
the traceback).

**SGLang's own counter-measure, and why it stopped running in the server actor.** SGLang knows about the shim:
`init_npu_backend()` imports it and then re-mocks `torch.cuda.is_available = lambda: False`
(`sglang/srt/hardware_backend/npu/utils.py:91-104`, "Re-mock torch.cuda.is_available cuz transfer_to_npu mocks it
True"). `model_runner.py:203-206` runs that function when the module is imported on NPU.

- Before #8978, `async_sglang_server.py` imported `sglang_rollout.sglang_rollout`, whose module-level
  `from sglang.srt.weight_sync.utils import ...` (lines 34-35) imports `model_runner`
  (`weight_sync/utils.py:10`). So the server actor ran `init_npu_backend()` too. The control log shows it in the
  server process `(pid=21188)`: the Megatron import warnings of `import sgl_kernel_npu` (lines 1815-1818), then the
  shim's ImportWarning (line 1819, 18:11:01 UTC), then `__init__` (line 1835, 18:11:03).
- After #8978 the server module imports `sglang.patch.sglang_patch` instead. Nothing in its module-level import
  closure imports `model_runner` any more (I checked SGLang's `entrypoints/engine.py`, `entrypoints/http_server.py`,
  `managers/tokenizer_manager.py` and `managers/io_struct.py` at `v0.5.10`: none mentions `model_runner`), so
  `init_npu_backend()` does not run in the actor, and whichever code imports the shim first decides the device.

**What imports the shim first now: MindSpeed.** #8978 also made `verl/workers/engine/__init__.py` import
`mindspeed.megatron_adaptor` as soon as that package is imported (lines 22-31). MindSpeed's adaptor imports
`torch_npu.contrib.transfer_to_npu` at module level (`mindspeed/megatron_adaptor.py:25`) and patches on import
(`patch_features()`, line 80: `set_log_config()` then `log.info("start to patch features in megatron adaptor.")`).
Tonight's log shows that adaptor running inside the server actors:

```
(SGLangHttpServer pid=21369) torch_npu/contrib/transfer_to_npu.py:347: ImportWarning:          # line 1831
(SGLangHttpServer pid=21369) /MindSpeed/mindspeed/features_manager/megatron_basic/requirements_basic.py:69   # line 1895
(SGLangHttpServer pid=21369) [Rank 0 | Local Rank 0] 2026-12-03 18:11:17,543 INFO [mindspeed.megatron_adaptor:33]
    => start to patch features in megatron adaptor.                                             # line 2066
```

and the actor's own first warning is in MindSpeed's rank-aware log format (line 2075, 18:11:25), where the control's
is in verl's format (line 1835, `WARNING:2026-12-02 18:11:03,178:agent loop only support ...`). On Dec 2 no server
process logged anything from MindSpeed.

## Fix

`0b520f7f` — `[rollout, sglang] fix: run SGLang's NPU backend init before building ServerArgs`

`verl/workers/rollout/sglang/async_sglang_server.py`, `SGLangHttpServer.launch_server`: on NPU (`is_npu_available`,
already exported by `verl.utils.distributed.device`), call SGLang's `init_npu_backend()` right before
`ServerArgs(**args)`. That is the function `model_runner` runs at import; calling it here restores the state the
server actor was in before #8978, whatever imported the shim earlier. The scheduler subprocesses still run it
themselves when they import `model_runner` (`init_npu_backend` is `_call_once` per process).

Test: `tests/workers/rollout/test_sglang_npu_server_launch_on_cpu.py`, two tests. `launch_server` is extracted
from the source and run against stand-ins, the way the neighbouring PD contract tests do. No SGLang, torch_npu or
device is needed.

## Validation (2026-12-04, CPU only, on `0b520f7f`)

Scratch venv inside the watch root (`work/scratch/venv`): Python 3.14.4, `pytest 9.2.0`.

- `python -m pytest -q -p no:cacheprovider tests/workers/rollout/test_sglang_npu_server_launch_on_cpu.py`:
  **2 passed**. Together with the two neighbouring PD contract files: **198 passed**.
- The same test against unmodified `main` (`67507893`), with only the source file swapped back: **1 failed, 1
  passed**. `test_npu_launch_undoes_the_cuda_shim_before_server_args` fails with `['ServerArgs'] == ['init_npu_backend',
  'ServerArgs']`: no NPU init before `ServerArgs`, so SGLang would infer `cuda`.
- `ruff 0.12.2` check and `ruff format --check`: clean on both files. `mypy 1.17.0`: `Success: no issues found in 2
  source files`. `python -m py_compile`: clean. `tests/special_sanity/check_import_boundaries.py`: passed over 318
  files. `check_device_api_usage.py`: the touched module is on its whitelist, skipped. `check_license.py` on the
  test directory, `validate_structure.py`: pass.
- **Not run:** the full `pre-commit run --all-files`, the `cpu_unit_tests` workflow, and anything on NPU.

## What is not established

- **The exact import that brings `verl.workers.engine` into the server actor.** The log proves the MindSpeed adaptor
  ran there; `verl/workers/engine/__init__.py` is the only place in verl that imports it at module level, so that
  package was imported in the actor. I did not find how. A static walk of the actor module's module-level imports at
  `67507893` reaches 70 verl modules and not that one; importing the module with every third-party package stubbed
  reaches the same 69-70 and never looks `mindspeed` up. So it happens through Ray's actor setup or through a real
  third-party import, which I cannot run here. The fix does not depend on it.
- **Whether the job passes on NPU with this change.** The NPU check is `quick_start_qwen3_0_6b_fsdp2_sglang_ascend`,
  18:05 UTC wave. It should get past the server launch. It then reaches the reference model's first
  `compute_log_prob`, where the `DriverConfig` signature waits unless `ci-fix/ascend-lce-triton-driver-config`
  lands too. Both branches touch different files and are needed for the job to go green.
- **Side effects of MindSpeed now running inside the server actor.** Its patches to Megatron and its logging
  configuration now apply in a process that serves HTTP and tokenizer requests. The log format of that actor's
  warnings changed (above). Nothing else is visible tonight, because the actor died at launch.
- **SGLang versions without `sglang.srt.hardware_backend.npu`.** The call is not guarded. verl pins `sglang==0.5.20`
  and the nightly image has `0.5.10`; both carry `init_npu_backend` at that path with the same re-mock (read from
  the `v0.5.20` tag). On an older SGLang on NPU the branch would now fail at the launch with an ImportError.
- The torch_npu source was read at tag `v2.8.0` of `Ascend/pytorch`; the image's `2.8.0.post2` has a shorter file
  (its ImportWarning is at line 347, not 416). The behaviour was not read from the image's own copy.

## Related upstream

- #8978 — introduced both halves (merged; `4b10abad` on `main`).
- `ci-fix/ascend-lce-triton-driver-config` — the other fix the same job needs.
- Duplicate-work checks (2026-12-04): no open issue or PR for `init_npu_backend`, `transfer_to_npu sglang`,
  `get_device_capability NoneType`, `ServerArgs device npu`, or the job name. The `get_device_capability` PR hits
  are older and unrelated (#8230 Blackwell MoE runner, #8284, #7134).
- No PR exists from the branch (`gh pr list --head lxb007981:ci-fix/sglang-npu-init-before-server-args --state all`).
- [#8962](https://github.com/verl-project/verl/pull/8962), "[rollout, sglang] fix: default to Ascend attention on NPU"
  (open, head `755bcd23`, reported `CONFLICTING` with `main` on 2026-12-04): edits the same `launch_server`, three
  lines, to pick the `ascend` attention backend on NPU. It does not touch `device`, so it neither fixes nor duplicates
  this branch. It is still on the pre-#8978 path and will need a rebase of its own.

## Second run of 2026-12-04: re-verification and additions

A second scheduled run analysed the same night. It had checked out the kit before the first run committed, so the
guard let it run. It pushed nothing: the fork head is still `0b520f7f`, and it changed no verdict.

- **Same cause, found independently**, before it read this record. It adds four pieces of evidence:
  - SGLang `v0.5.10` read from the tag's source archive, module-level imports walked with relative imports followed:
    from `sglang.srt.entrypoints.http_server` 417 modules are reachable at import time and `model_runner` is not one of
    them; from `sglang.srt.weight_sync.utils`, `model_runner` is one step away and `hardware_backend.npu.utils` the next.
  - SGLang's `get_device()`, taken from that source and executed against a stand-in `torch`: no shim gives `npu`; the
    shim alone gives `cuda`; the shim followed by the re-mock of `init_npu_backend()` gives `npu`.
  - The `pip list` blocks of the Dec 2 control and of the failing job are identical apart from node process ids.
  - MindSpeed at the image's tag, `core_r0.16.0` (the Dockerfile's checkout; `mindspeed 0.16.0 /MindSpeed` in the job
    log, line 216): `mindspeed/megatron_adaptor.py:11` is `from torch_npu.contrib import transfer_to_npu`;
    `patch_features` is defined at line 24 and called at line 66. The line numbers 25 and 80 quoted above are those of
    MindSpeed's default branch (read on 2026-12-04: import at 25, `patch_features` called at 80), where the same
    statements sit further down.
- **Still open, checked a second way.** The import that brings `verl.workers.engine` into the server actor was not
  found again: the walk reaches 57 verl modules from the actor module and not that one, verl declares no
  `verl.plugins` entry point of its own, and the job log has no plugin lines.
- **Scope.** With `device="cuda"` SGLang also skips `_handle_npu_backends` (`server_args.py:1052-1063`: NPU attention
  backend, page size 128, prefill and graph sizes). The two Megatron+SGLang jobs fail earlier, at the Megatron-Bridge
  import, so they have not met this yet; they would be expected to on the first image that has Megatron-Bridge and
  MindSpeed. The fix covers all three sglang jobs.
- **An alternative fix, drafted and not pushed.** Pass `device="npu"` to `ServerArgs` when torch_npu reports an NPU,
  from a helper in `verl/workers/rollout/sglang/patch/sglang_patch.py`. It needs nothing beyond SGLang's public
  `device` argument; its three CPU tests passed and it failed the NPU case with its one effective line disabled. It
  was dropped for two reasons: one branch per signature, and the pushed branch restores exactly the state the actor
  was in on the nights the launch worked, where the alternative leaves `torch.cuda.is_available()` answering true in
  that process. Not kept anywhere; this paragraph is its record.
- **Tests re-run** in a fresh venv (Python 3.14.4, `torch 2.15.0+cpu`, `pytest 9.2.0`, `ray 2.60.1`, `ruff 0.12.2`):
  `test_sglang_npu_server_launch_on_cpu.py` **2 passed**; with `main`'s `async_sglang_server.py` in the tree,
  **1 failed, 1 passed** (`['ServerArgs'] == ['init_npu_backend', 'ServerArgs']`). `ruff` check and format clean;
  license, import-boundary, test-structure and naming hooks pass. `mypy` was not repeated.
- **Duplicate-work addition:** #8962, above.
