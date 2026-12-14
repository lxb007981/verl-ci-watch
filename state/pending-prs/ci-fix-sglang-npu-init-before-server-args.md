# Pending fix branch — ci-fix/sglang-npu-init-before-server-args

> **STATUS 2026-12-14: SUPERSEDED by upstream [#9153](https://github.com/verl-project/verl/pull/9153) (`5cae9ee9`, merged 2026-12-13 13:17 UTC). Do not open a PR; safe for human deletion.**
> - Verified in the 2026-12-13 18:05 UTC wave (`main` `9cd40aac`, run [49144592378](https://github.com/verl-project/verl/actions/runs/49144592378)): both `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` ([151177166120](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166120)) and `quick_start_qwen3_0_6b_megatron_sglang_ascend` ([151177166192](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166192)) launched all 4 SGLang 1.0.0 servers cleanly and completed full 1,319-prompt GSM8K validation with 0 failures before hitting the separate `DriverConfig._active` bug in `lce_asc.py:115`.
> - Branch remains untouched on the fork at `2fbeb85a` (not rebased or pushed).

> **STATUS 2026-12-10: not rebased, not pushed. The same root cause is back on the SGLang 1.0.0 image, with a new
> symptom, and an open upstream PR fixes it. Do not open a PR from this branch while #9153 is open.**
> - #9134 (`24385f9d`) put SGLang 1.0.0 into both Ascend SGLang images; the 2026-12-09 waves were the first on it.
>   The `admin_auth_headers` import error is gone. Both quick-start SGLang jobs now die in every scheduler's
>   `load_model` with `RuntimeError: SGLang only supports sm75 and above.`:
>   [148537794914](https://github.com/verl-project/verl/actions/runs/48369580116/job/148537794914),
>   [148537794930](https://github.com/verl-project/verl/actions/runs/48369580116/job/148537794930).
> - Same mechanism as this record describes, read tonight from the `v1.0.0` sources through the GitHub API:
>   `Engine._launch_subprocesses` calls `server_args.resolve_once()` in the server actor. With `device` unset,
>   `handle_missing_default_values` (`arg_groups/serving_hook.py`) calls `get_device()` (`utils/device.py`), which
>   answers `cuda` whenever `torch.cuda.is_available()` is true, before it asks `is_npu()`. The failure itself shows
>   that SGLang's `init_npu_backend()` had not run in the actor before that point; consistent with it,
>   `scheduler.py` and `tp_worker.py` at `v1.0.0` import `model_runner` lazily, as before. I did not trace the
>   actor's full import closure. In the scheduler, `model_runner.py:1382` calls `maybe_downgrade_dtype_for_legacy_gpu` under
>   `if self.device == "cuda":`, and `torch.cuda.get_device_capability()` there is the `(0, 0)` that
>   `init_npu_backend()` mocks, so the `sm75` check raises.
> - **#9153 (open since 2026-12-10 06:59 UTC, by the author of #9134) fixes it differently**: on NPU it sets
>   `engine_kwargs["device"] = "npu"` when unset, and defaults `attention_backend` to `ascend`. Its description
>   reports a local replay on two groups of 8 A3 NPUs with a local #9134 image; hosted Actions are unverified.
> - If #9153 merges, this branch is superseded and can be deleted with its two files. If it is closed without
>   merging, rebase this branch onto `main` and re-verify it against SGLang `v1.0.0`.
> - The branch stays on the fork at `2fbeb85a` (on `d8814ac5`). It was not rebased on 2026-12-09 or 2026-12-10 and
>   has not been run anywhere.

> **STATUS 2026-12-08: rebased and force-pushed with lease. The signature was not reached: the job now dies earlier, at an import that needs SGLang 1.0.0.**
> - Commit `2fbeb85a` on `main` `d8814ac5` (was `75242ac8` on `727af8a7`). The source block is unchanged and sits right
>   before `ServerArgs(**args)`. The rebase crossed #9078, which reworked `launch_server`; the test's stand-ins were
>   updated for it. No PR was opened.
> - The image moved. The 2026-12-07 18:05 UTC job prints CANN 9.1.0 and sglang 0.5.20 and fails before any server is
>   launched, at `http_server_engine.py:62`: `ImportError: cannot import name 'admin_auth_headers'`
>   ([146864555093](https://github.com/verl-project/verl/actions/runs/47886402831/job/146864555093)). verl `main` has
>   pinned `sglang==1.0.0` since #9078 (merged 2026-12-07 05:45 UTC); the image has v0.5.20. That gap is a separate
>   entry in the memory and has no branch.
> - CPU tests on `2fbeb85a`: 2 passed (198 with the two PD contract files); with `main`'s source file, 1 failed, 1
>   passed. `ruff`, `mypy`, `py_compile`, four hooks and the PR gate were re-run.
> - **Whether this fix is needed on the new image is unobserved.** Details under "2026-12-08" at the end of this record.

> **STATUS 2026-12-07: rebased and force-pushed with lease; still failing on `main`, fourth night. The job's image is about to change.**
> - Commit `75242ac8` on `main` `727af8a7` (was `3f69526f` on `acaee214`), identical patch (`git range-diff` `=`). Two commits
>   landed in between, #8955 and #9029; both touch workflows and Dockerfiles only, nothing under `verl/`, `tests/` or
>   `requirements*`. No PR was opened.
> - The 2026-12-06 waves fail the same way, four minutes in:
>   [146188068081](https://github.com/verl-project/verl/actions/runs/47682981966/job/146188068081).
> - CPU tests re-run on `75242ac8`: 2 passed (198 with the neighbouring PD contract files); with `main`'s source file,
>   1 failed, 1 passed. Also re-run: `ruff`, `mypy`, the sanity hooks and verl's own PR gate (both scripts accept).
> - **New, and not run:** #8955 moved the CANN 9.1.0 SGLang image onto the `latest-sglang-a3-ubuntu` tag on Quay at
>   02:43 UTC on Dec 7. The mirror the nightly pulls from still served the 2026-09-28 image at 04:04 UTC. On the new image
>   SGLang is v0.5.20: `init_npu_backend` exists at the same path and does the same re-mock (read tonight from the tag).
>   Whether the launch fails there too is not known; see the last section.

> **STATUS 2026-12-06: unchanged; still failing on `main` `acaee214`, third night.**
> - `origin/main` did not move since 2026-12-05, so the commit stays `3f69526f` on `acaee214` (its parent; ahead 1,
>   behind 0). Nothing was pushed, and no PR was opened.
> - The 2026-12-05 waves fail the same way, four minutes in:
>   [145772176966](https://github.com/verl-project/verl/actions/runs/47551551561/job/145772176966).
>   Details under "Re-verification of 2026-12-06" at the end of this record.
> - Re-run tonight without torch: `py_compile` of both files, clean. The pytest suites were not repeated; the
>   2026-12-05 results stand for this exact commit.

> **STATUS 2026-12-05: rebased and force-pushed with lease; still failing on `main` `acaee214`.**
> - Commit `3f69526f` on `main` `acaee214` (was `0b520f7f` on `67507893`), identical patch (`git range-diff` `=`).
>   Ten commits landed on `main` in between; none touches `async_sglang_server.py`.
> - The 2026-12-04 waves fail the same way, four minutes in:
>   [145254228217](https://github.com/verl-project/verl/actions/runs/47393911020/job/145254228217).
>   Details under "Re-verification of 2026-12-05" at the end of this record.
> - CPU tests re-run on `3f69526f`: 2 passed (198 with the neighbouring PD contract files); with `main`'s source file,
>   1 failed, 1 passed.

- **Branch:** `ci-fix/sglang-npu-init-before-server-args` (one commit, `2fbeb85a`, on `origin/main` `d8814ac5`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/sglang-npu-init-before-server-args
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/sglang-npu-init-before-server-args
- **PR body to reuse:** `state/pending-prs/ci-fix-sglang-npu-init-before-server-args.body.md` (no PR opened)
- **PR title:** `[rollout, sglang] fix: run SGLang's NPU backend init before building ServerArgs`
- **Prepared:** 2026-12-04 (commit `0b520f7f` on `67507893`, covering the 2026-12-03 waves); **rebased 2026-12-05** onto
  `acaee214` (`3f69526f`); **rebased 2026-12-07** onto `727af8a7` (`75242ac8`); **rebased 2026-12-08** onto
  `d8814ac5` (`2fbeb85a`)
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

## Re-verification of 2026-12-05

Written by the run of 2026-12-05, after the 2026-12-04 waves (17:08 / 18:05 / 19:07 UTC), all on `main` `acaee214`.

**Still failing, same signature.** Run 47393911020, job
[145254228217](https://github.com/verl-project/verl/actions/runs/47393911020/job/145254228217) (2026-12-04 18:05 UTC,
pod `10.0.2.252`, driver `25.5.1`, CANN toolkit 8.5.0). Log: `data/2026-12-05/logs/r47393911020_145254228217_quick_start_qwen3_0_6b_fsdp2_sglang_ascend.log`.

- The trainer started at 18:06:39 UTC (log:673) and exited with code 1 at 18:09:27 (log:2219, 2243). One step was configured
  (`Total training steps: 1`, log:1590); no `Training Progress` line. The training engines were built (`actor and ref
  model engine initialized`, log:1817, 18:08:26).
- The first scheduler traceback (log:2015-2038) ends in the same place as on Dec 3:

```
File "/sglang/python/sglang/srt/model_executor/model_runner.py", line 507, in initialize
    self.load_model()
File "/sglang/python/sglang/srt/model_executor/model_runner.py", line 1082, in load_model
    if torch.cuda.get_device_capability()[0] < 8:
TypeError: 'NoneType' object is not subscriptable
```

- The driver then fails with `ray.exceptions.ActorDiedError: The actor died unexpectedly before finishing this task.`
  for `class_name: SGLangHttpServer` (log:2152-2153), raised at `verl/workers/rollout/sglang/async_sglang_server.py:922`
  in `launch_servers` (log:2147).
- Same image as the two nights before: `sglang 0.5.10` (log:331), `sgl_kernel_npu 2026.2.1` (log:330), `mindspeed 0.16.0`
  (log:216), `torch 2.8.0` / `torch_npu 2.8.0.post2` (log:353, 355), `triton 3.5.0` / `triton_ascend 3.2.2` (log:364-365).
- MindSpeed's adaptor again runs inside the server actor, now with its own timestamp: the shim's ImportWarning is the
  actor's first line (log:1888, 18:08:42.736), the adaptor logs `start to patch features in megatron adaptor` at
  `18:08:42,878` (log:2081), and the constructor's last warning, `async_sglang_server.py:215`, at `18:08:50,572`
  (log:2089). In the Dec 2 control the same constructor warning comes 1.8 s after the shim's line (control log:1819 and
  1835); here it is 7.8 s. I fetched the control again tonight
  (`extra/r46935676387_143656591543_quick_start_qwen3_0_6b_fsdp2_sglang_ascend_dec2_control.log`): no
  `mindspeed.megatron_adaptor` line sits under a `SGLangHttpServer` pid in it.

**Rebase.** `origin/main` moved from `67507893` to `acaee214` (ten commits). None touches
`verl/workers/rollout/sglang/async_sglang_server.py`. `0b520f7f` -> `3f69526f`; `git range-diff` reports the commit `=`.
Pushed with `--force-with-lease` on the old head. `is_npu_available` still exists in
`verl/utils/distributed/device.py:62`, and the hunk's context lines are unchanged.

**Tests re-run on `3f69526f`**, CPU only, in a venv under `work/scratch/` (Python 3.14.4, `pytest 9.2.0`; the two
Python branches' checks also had `torch 2.15.0+cpu`, `ray 2.60.1`, `tensordict 0.14.3` installed).

| check | on the branch | with `main`'s `async_sglang_server.py` |
|---|---|---|
| `test_sglang_npu_server_launch_on_cpu.py` | 2 passed | 1 failed, 1 passed |
| the same plus `test_pd_contracts_on_cpu.py` and `test_multi_pd_contracts_on_cpu.py` | 198 passed | not run |

The failing case is the NPU one: `['ServerArgs'] == ['init_npu_backend', 'ServerArgs']`, i.e. no NPU init before
`ServerArgs` on `acaee214`.

- `ruff 0.12.2` check and format: clean on both files. `py_compile`: clean.
- `tests/special_sanity/check_import_boundaries.py --directory ./verl`: passed across 319 files.
  `validate_structure.py`: good. `check_license.py --directories tests/workers/rollout`: no assertion.
  `check_device_api_usage.py --directory ./verl`: 268 files success, none failed; the touched module is on its
  whitelist and is skipped.
- **verl's own PR gate, run locally** (the work clone at `acaee214`): `tests/special_sanity/check_pr_title.py` accepts
  the prepared title (`modules: ['rollout', 'sglang'], type: fix`); `check_pr_description.py` accepts the prepared body.
- `mypy 1.17.0`: `Success: no issues found in 2 source files`. **This is weak evidence:** verl's `[tool.mypy]` in
  `pyproject.toml` sets `ignore_errors = true` and lifts it for three modules only (`verl.trainer.config.algorithm`,
  `verl.trainer.ppo.core_algos`, `verl.trainer.ppo.reward`). For this branch's files mypy checks that they parse and
  nothing more. The 2026-12-04 entries above cite mypy without that qualification.
- **Not run:** the full pre-commit suite, the `cpu_unit_tests` workflow, and anything on NPU.

**The open import question, narrowed again.** Which import brings `verl.workers.engine` into the server actor is still
not known. Three things were excluded tonight:

- A static walk of `acaee214` that follows imports at every nesting level (not only module level), resolves relative
  imports and enters the parent packages' `__init__` files: from `verl.workers.rollout.sglang.async_sglang_server`,
  69 verl modules are reachable at import time and 176 with deferred imports; every chain to `verl.workers.engine`
  goes through deferred imports in `verl.trainer.distillation.*` that this job never calls. The walk finds chains where
  they exist (from `verl.trainer.main_ppo` it reaches the package through `trainer_base` -> `engine_workers`).
- Ray's constructor arguments. The actor is created with `config` (a `RolloutConfig` from
  `omega_conf_to_dataclass(config.actor_rollout_ref.rollout)`) and `model_config` (the `DictConfig`
  `config.actor_rollout_ref.model`). I rebuilt both with the job's overrides through hydra `compose`, cloudpickled them,
  and unpickled each in a fresh interpreter with an import trace: the `RolloutConfig` loads 51 verl modules and the
  `DictConfig` none; neither loads `verl.workers.engine`. Both classes are pickled by reference.
- The constructor's helpers. `omega_conf_to_dataclass(..., dataclass_type=HFModelConfig)` is an `OmegaConf.to_object`,
  not a hydra instantiate, and nothing under `verl/utils/`, `verl/plugin/`, `verl/workers/rollout/` or
  `verl/workers/config/` imports the engine package (only a comment in `verl/workers/config/optimizer.py:225` names
  it). The job's Ray runtime env has no worker setup hook (`ray init kwargs`, log:712).

So the import happens through a real third-party import or inside Ray's worker start, neither of which can be run
here. The fix does not depend on the answer: it restores SGLang's own init in the actor whatever imported the shim first.

**Duplicate-work checks, repeated 2026-12-05:** no open PR or issue for `init_npu_backend`, `transfer_to_npu sglang`,
`ServerArgs device npu`, `get_device_capability` (one unrelated closed issue, #3028) or the job name. No PR exists from
the branch. #8962 is unchanged: open, not a draft, head `755bcd23`, `CONFLICTING` with `main`, last updated 2026-12-02.

## Second run of 2026-12-05: re-verification and additions

A second scheduled run analysed the same night, after the first one had committed. It pushed nothing: the fork head is
still `3f69526f`, and `origin/main` is still `acaee214`. It changed no verdict. Its part of the report is the last
section of `reports/2026-12-05.md`.

- **Tests re-run here**: `pytest 9.2.0` in a fresh venv under `work/scratch/`, no torch, SGLang or torch_npu, work clone
  at `3f69526f`. `test_sglang_npu_server_launch_on_cpu.py`: **2 passed**; with `test_pd_contracts_on_cpu.py` and
  `test_multi_pd_contracts_on_cpu.py`: **198 passed**; with `main`'s `async_sglang_server.py` placed over the branch's:
  **1 failed, 1 passed** (`['ServerArgs'] == ['init_npu_backend', 'ServerArgs']`). `py_compile`: clean.
- **The condition is a constant, checked.** `is_npu_available` is a module-level bool on `acaee214`
  (`verl/utils/distributed/device.py:62`, `is_npu_available = is_torch_npu_available()`). So `if is_npu_available:` is
  not an always-true function object, and a CUDA launch does not reach the import. The branch adds the name to an
  import that `main` already has on line 46.
- **SGLang v0.5.10's `init_npu_backend`, read from the tag again**
  (`python/sglang/srt/hardware_backend/npu/utils.py`). It is wrapped in `_call_once`. It asserts `is_npu()`, imports
  `sgl_kernel_npu`, `torch_npu` and `torch_npu.contrib.transfer_to_npu`, sets `torch.cuda.is_available = lambda: False`,
  and sets `torch_npu.npu.config.allow_internal_format = True` and `set_compile_mode(jit_compile=False)`. The last two
  are process-wide settings. By the analysis of 2026-12-04 the actor already ran this function on the nights the launch
  worked, through the `model_runner` import, so the branch restores what the actor had and adds nothing else. I did not
  re-fetch the control log tonight.
- **Same patch, checked another way.** The old commit `0b520f7f` cannot be fetched by hash from the fork. Through the
  commits API its `async_sglang_server.py` blob is `bfafdad0…` and its test blob `aea70faa…`, both identical to the
  rebased commit.
- **The import question, two more candidates excluded.** The NPU platform's `get_ray_init_kwargs`
  (`verl/plugin/platform/platform_npu.py:148-157`) returns one environment variable,
  `RAY_EXPERIMENTAL_NOSET_ASCEND_RT_VISIBLE_DEVICES`, and `get_ppo_ray_runtime_env`
  (`verl/trainer/constants_ppo.py:152-207`) environment variables only. A search of `verl/`, `tests/`, `examples/` and
  `.github/` on `acaee214` finds `worker_process_setup_hook` only in a docstring (`platform_base.py:264`) and a comment
  (`main_ppo.py:81`): no code sets one. On the log order: the actor's constructor print is at log:2085, after the
  adaptor line at log:2081 and about eight seconds after the shim's warning at log:1888. Ray tails a worker's stdout and
  stderr separately, so this does not place the import before the constructor or inside it. Still not found; the fix
  does not depend on it.
- **Upstream unchanged:** [#8962](https://github.com/verl-project/verl/pull/8962) open, `CONFLICTING`, head `755bcd23`;
  no PR from the branch; a search of open PRs for `init_npu_backend` or `transfer_to_npu` returns nothing.
- **Not repeated:** `ruff`, the hooks, the PR gate, anything on NPU.

## Re-verification of 2026-12-06

`origin/main` is still `acaee214`, and the fork head is still `3f69526f`, whose parent is `acaee214` (ahead 1, behind
0). Nothing was pushed and no PR was opened. This section covers the 2026-12-05 waves; the report is
`reports/2026-12-06.md`.

- **Third night on the same signature.** Run [47551551561](https://github.com/verl-project/verl/actions/runs/47551551561), job
  [145772176966](https://github.com/verl-project/verl/actions/runs/47551551561/job/145772176966) (2026-12-05 18:05 UTC wave,
  pod `10.0.1.246`, driver `26.0.rc3`). The trainer started at 18:06:16 (log:673), one step was configured (log:1669), the
  training engines were built at 18:07:53 (log:1805), and the SGLang schedulers died at 18:08:48 (log:1981-2004). The
  driver then got `ActorDiedError` for `SGLangHttpServer` at `async_sglang_server.py:922` (log:2086-2134); the training
  step failed with exit code 1 at 18:08:54 (log:2179, 2204). Same frames: `scheduler.py:385` -> `:632` -> `:600` ->
  `tp_worker.py:261` -> `:344` -> `model_runner.py:427` -> `:507` -> `:1082`, `TypeError: 'NoneType' object is not
  subscriptable`, on all eight TP workers (two printed, log:1981 and 2016; six more, log:2146-2169).
- **Same image:** `sglang 0.5.10`, `sgl_kernel_npu 2026.2.1`, `mindspeed 0.16.0`, `tensordict 0.10.0`, `torch 2.8.0`,
  `torch_npu 2.8.0.post2`, `triton 3.5.0`, `triton_ascend 3.2.2` (log:330-365).
- **The cause reads the same in this log.** The shim's ImportWarning is the server actor's first line (log:1825,
  18:08:10) and MindSpeed's adaptor logs `start to patch features in megatron adaptor` half a second later (log:1896).
- **The defect is still on `acaee214`.** `verl/workers/rollout/sglang/async_sglang_server.py` (blob `d2e5111b…`) builds
  `ServerArgs(**args)` on line 442 and contains no reference to `init_npu_backend` or `hardware_backend`.
- **The job still runs with the fused kernel on** (`use_fused_kernels: True`, `impl_backend: auto`, log:857 and 868), so
  it reaches the LCE driver guard once the launch is fixed. That signature was not observed again tonight.
- **Checks run tonight, none needing torch:** `py_compile` of the branch's two files at `3f69526f`, clean. **Not
  repeated:** the pytest suites, `ruff`, `mypy`, the hooks and the PR gate. The 2026-12-05 results stand for this exact
  commit.
- **The import question, one more candidate excluded.** `verl/__init__.py` loads every installed entry point of the
  `verl.plugins` group when `verl` is imported (lines 55-76), so a plugin installed only on the image would have been a
  candidate. It is not the importer. In the trainer's main process (the lines without a pid tag) `verl` is imported
  between 18:06:23 (log:674) and 18:06:26, when `main()` prints its first line (log:678), and none of that process's
  157 log lines mentions `transfer_to_npu`. A plugin that imported `verl.workers.engine` would have imported the shim
  there too, in every process alike. Within `verl/`, `mindspeed.megatron_adaptor` is imported only by
  `verl/workers/engine/__init__.py:29` (and, in a module-level `try` block, `engine/mindspeed/transformer_impl.py:19`).
  The importing statement is still not identified; the fix does not depend on it.
- **Upstream unchanged:** [#8962](https://github.com/verl-project/verl/pull/8962) open, not a draft, `CONFLICTING`, head
  `755bcd23`, last updated 2026-12-02. No open PR for `init_npu_backend`, `transfer_to_npu sglang` or `lce_asc`, and
  no open issue or PR for `get_device_capability`. No PR from the branch.

## Re-verification of 2026-12-07

`origin/main` moved from `acaee214` to `727af8a7` after the waves: #8955 (`de8f154d`, 02:10 UTC on Dec 7) and #9029
(`727af8a7`, 03:40 UTC). Nine files changed, all workflows, Dockerfiles and one doc. The fork head was `3f69526f` and is
now `75242ac8`, pushed with `--force-with-lease`. This section covers the 2026-12-06 waves; the report is
`reports/2026-12-07.md`.

- **Fourth night on the same signature.** Run [47682981966](https://github.com/verl-project/verl/actions/runs/47682981966), job
  [146188068081](https://github.com/verl-project/verl/actions/runs/47682981966/job/146188068081) (2026-12-06 18:05 UTC wave,
  pod `10.0.4.11`, driver `25.5.1`, CANN toolkit 8.5.0). The trainer started at 18:06:19 (log:674); one step was configured
  (log:1592); the training engines were built at 18:08:27 (log:1814); the SGLang schedulers died at 18:09:29
  (log:2013-2036), one line after `torch.npu.get_device_capability isn't implemented!` (log:2009-2012). The driver then got
  `ActorDiedError` for `SGLangHttpServer` at `async_sglang_server.py:922` (log:2123-2171); the training step failed with exit
  code 1 at 18:09:38 (log:2215, 2240). Same frames: `scheduler.py:385` -> `:632` -> `:600` -> `tp_worker.py:261` -> `:344` ->
  `model_runner.py:427` -> `:507` -> `:1082`, `TypeError: 'NoneType' object is not subscriptable`, on all eight TP workers
  (two printed, log:2013 and 2038; six more, log:2182-2205).
- **Same image:** `sglang 0.5.10` (log:331), `sgl_kernel_npu 2026.2.1` (log:330), `mindspeed 0.16.0` (log:216), `tensordict
  0.10.0` (log:348), `torch 2.8.0` / `torch_npu 2.8.0.post2` (log:353, 355), `triton 3.5.0` / `triton_ascend 3.2.2`
  (log:364-365), `verl 0.10.0.dev0` baked in (log:373).
- **The cause reads the same.** The shim's ImportWarning is the server actor pid 23163's first line (log:1886, 18:08:45), and
  MindSpeed's adaptor logs `start to patch features in megatron adaptor` under the `SGLangHttpServer` pids at 18:08:45,567
  (log:2082) and 18:08:46,710 (log:2087).
- **The defect is still on `727af8a7`.** `async_sglang_server.py` builds `ServerArgs(**args)` on line 442 and has no
  `init_npu_backend` or `hardware_backend` (`git grep` on `origin/main`). `is_npu_available` is still defined at
  `verl/utils/distributed/device.py:62`.
- **The job still runs with the fused kernel on** (`use_fused_kernels: True`, `impl_backend: auto`, log:858 and 869). The LCE
  signature was not observed again, for a fourth night.
- **Checks run tonight on `75242ac8`**, CPU only, in a venv under `work/scratch/` (Python 3.14.4, `pytest 9.2.0`; no torch,
  SGLang or torch_npu), from the repo root. `test_sglang_npu_server_launch_on_cpu.py`: **2 passed**. With
  `test_pd_contracts_on_cpu.py` and `test_multi_pd_contracts_on_cpu.py`: **198 passed**. With `main`'s
  `async_sglang_server.py` placed over the branch's: **1 failed, 1 passed**
  (`['ServerArgs'] == ['init_npu_backend', 'ServerArgs']`). `py_compile` of both files: clean.
  `check_import_boundaries.py --directory ./verl`: passed across 319 files. `validate_structure.py`: good.
  `ruff 0.12.2` check: all checks passed; `ruff format --check`: 2 files already formatted. `mypy 1.17.0`:
  `Success: no issues found in 2 source files` (weak evidence, as noted above). `check_license.py --directories
  tests/workers/rollout`: exit 0, no assertion. `check_device_api_usage.py --directory ./verl`: exit 0, no failure; the
  touched module is on the whitelist and is skipped.
- **verl's own PR gate, run locally** (the work clone at `727af8a7`; the two scripts given the prepared title and body
  through the environment variables and an event file they read): `check_pr_title.py` and `check_pr_description.py`
  both accept. This time it is the gate itself, not the re-implementation of 2026-12-06.
- **Not run:** the full pre-commit suite, the `cpu_unit_tests` workflow, anything on NPU.
- **#8962 moved.** Its head is now `e398d7dd` (a merge of `main`, committed 02:37 UTC on Dec 7) and GitHub reports it
  `MERGEABLE`, no longer conflicting. Its diff is still three added lines in `launch_server`, at lines 302-307 (the attention
  backend default). It does not touch `device`. This branch's hunk is at lines 442-452; the two do not overlap.
- **Upstream searches, repeated:** no open PR or issue for `init_npu_backend`, `transfer_to_npu` or `get_device_capability`.
  No PR from the branch.

**The job's image is about to change. None of this was run.**

- #8955 ("restore standard latest tags for CANN 9.1.0 images") makes `docker-build-ascend-sglang-a3.yml` push its CANN 9.1.0
  image as `latest-sglang-a3-ubuntu` (line 211 on `727af8a7`; before it was `latest-sglang-cann9.1.0-a3-ubuntu`). That is the
  tag the three sglang nightly jobs pull (`nightly_ascend.yml` lines 290, 530, 572), from the SWR mirror.
- Its push run [47733800573](https://github.com/verl-project/verl/actions/runs/47733800573) finished the job
  `merge-cann9.1.0` at 02:43:19 UTC. On Quay the tag now points to `sha256:88e253cd…`, last modified 02:43:14 UTC, with
  children created at 02:31 and 02:34 UTC and `ASCEND_TOOLKIT_HOME=/usr/local/Ascend/cann-9.1.0`. It had pointed to
  `sha256:e72a7c12…` since 2026-09-28.
- The mirror still served the old image at 03:50 and at 04:04 UTC: `sha256:a0b27bc5…`, children created 2026-09-28,
  `cann-8.5.0`. The waves of Dec 6 therefore ran on the old image; whether those of Dec 7 do depends on when the mirror
  follows. It does follow Quay: for `latest-vllm-a3-ubuntu` its digest equals Quay's.
- What the new image holds, read from `Dockerfile.ascend.sglang_9.1.0_a3`: a Python 3.12 base, sglang `v0.5.20` from source,
  `torch-npu 2.10.0.post6` on arm64, Megatron-LM `core_v0.18.0`, Megatron-Bridge `v0.5.0`. No verl job has run
  Megatron+SGLang on it: the two PR-level jobs of `e2e_ppo_trainer_megatron_sglang_ascend.yml` are still
  `if: ${{ false }}`.
- **For this fix on the new image, by source.** `init_npu_backend` exists at
  `python/sglang/srt/hardware_backend/npu/utils.py:198` of sglang `v0.5.20`, wrapped in `_call_once`; it imports the shim and
  re-mocks `torch.cuda.is_available` to `False` (lines 197-221), so the call this branch adds stays valid. In torch_npu's
  torch 2.10.0 line (`Ascend/pytorch` tag `v26.2.0-pytorch2.10.0`; I did not map the tag to the image's `post6`)
  `get_device_capability` is still patched onto `torch.cuda` (`transfer_to_npu.py:43`) and returns `None` unless
  `TORCH_NPU_DEVICE_CAPABILITY` is set (`npu/__init__.py:564-599`). sglang `v0.5.20` no longer calls
  `get_device_capability` in `model_runner.py`; it takes its device from `get_device().device` at init
  (`model_runner.py:352`) and moved `ServerArgs`' device field into `sglang.srt.arg_groups.fields.device`. I did not trace
  whether a server actor left on the shim still ends up with `device == "cuda"` there.
- **The next log of this job decides it.** If it fails on a different signature, that is a new entry, not this one.

## Second run of 2026-12-07: re-verification and additions

Written by the second scheduled run,
[47749069135](https://github.com/lxb007981/verl-ci-watch/actions/runs/47749069135). It pushed nothing and moved no
counter. Its part of the report is the last section of `reports/2026-12-07.md`.

- **Same signature, read again.** [146188068081](https://github.com/verl-project/verl/actions/runs/47682981966/job/146188068081):
  trainer started 18:06:19 UTC (log:674), one step configured (log:1866), engines built 18:08:27 (log:1814), eight
  schedulers dead by 18:09:29 (log:2009-2036 and 2180-2205), `ActorDiedError` for `SGLangHttpServer` at
  `async_sglang_server.py:922` (log:2123-2171), exit code 1 at 18:09:38 (log:2215, 2240). The shim's ImportWarning is
  the server actor's first line (log:1886); MindSpeed's adaptor follows (log:2082, 2087).
- **The branch.** Fork head `75242ac8` has `727af8a7` for its parent. Through the compare API its blobs equal those of
  the previous head `3f69526f`: `bfafdad0…` for `async_sglang_server.py` (11 added, 1 removed), `aea70faa…` for the
  test. `py_compile` of both files, clean. The pytest suites were not repeated; the first run's results stand for the
  same commit.
- **Addition: the new image keeps the Triton pair the next failure of this job needs.** Its build log
  (job [146349014866](https://github.com/verl-project/verl/actions/runs/47733800573/job/146349014866) of run
  [47733800573](https://github.com/verl-project/verl/actions/runs/47733800573)) installs `triton-ascend==3.2.2` from
  `requirements-npu.txt` and ends with `triton 3.5.0` / `triton_ascend 3.2.2`. So on the new image this fix leads to
  the LCE guard, as on the old one. The remark in the first run's part of the LCE record, that the LCE signature "may
  never be observed again" on that image, does not hold; that record carries the correction.
- **Addition: the rest of the image's package list**, from the same log: sglang 0.5.20, sgl_kernel_npu 2026.9.0,
  megatron-core 0.18.0, megatron-bridge 0.5.0, mindspeed 0.18.0, tensordict 0.14.3, torch 2.10.0, torch_npu
  2.10.0.post6, transformers 5.12.1, verl 0.11.0.dev0, on Python 3.12.13.
- **The three v0.5.20 source facts, read again from the tag** (three files fetched through the API, not executed):
  `get_device()` returns `"cuda"` whenever `torch.cuda.is_available()` is true (`python/sglang/srt/utils/common.py`,
  lines 896-908); `model_runner.py:352` sets `self.device = get_device().device`, and the file has no
  `get_device_capability` call; `init_npu_backend()` is at `hardware_backend/npu/utils.py:198`, with the re-mock of
  `torch.cuda.is_available` on line 219. So the condition this fix removes in the server actor is the same on v0.5.20.
  Whether the launch fails without the fix on the new image is still not traced.
- **Upstream, read again:** [#8962](https://github.com/verl-project/verl/pull/8962) is open, not a draft, `MERGEABLE`,
  head `e398d7dd`. No PR exists from the branch. A search of open PRs for `init_npu_backend` or `transfer_to_npu`
  returns nothing.
- **Not repeated:** `ruff`, `mypy`, the hooks, the PR gate, anything on NPU.

## 2026-12-08: the job fails earlier, so this signature was not reached

- **The job.** [146864555093](https://github.com/verl-project/verl/actions/runs/47886402831/job/146864555093)
  (2026-12-07 18:05 UTC wave, `main` `8fe1cc2a`, pod `10.0.1.188`, driver `26.1.3`). The trainer started at 18:07:30 UTC
  (log:677) with one step configured; the training step failed with exit code 1 at 18:09:40 (log:2312). No server was
  launched. All eight `WorkerDict.actor_rollout_ref_init_model()` tasks die in
  `engine_workers.py:730 init_model` -> `rollout/base.py:160 get_rollout_class` -> `sglang_rollout.py:33` ->
  `http_server_engine.py:62` (log:2214-2282):

```
File "/__w/verl/verl/verl/workers/rollout/sglang/http_server_engine.py", line 62, in <module>
    from sglang.srt.utils.auth import admin_auth_headers, bearer_auth_headers
ImportError: cannot import name 'admin_auth_headers' from 'sglang.srt.utils.auth' (/sglang/python/sglang/srt/utils/auth.py)
```

- **The image is the CANN 9.1.0 one.** CANN toolkit 9.1.0 (log:45), sglang 0.5.20 (log:335), `sgl_kernel_npu 2026.9.0`
  (log:334), torch 2.10.0 / `torch_npu 2.10.0.post6` (log:356, 359), triton 3.5.0 / `triton_ascend 3.2.2` (log:367-368),
  Python 3.12.13, `megatron-bridge 0.5.0+fcbb603` (log:227). The mirror followed between 04:58 UTC on Dec 7 and this wave.
- **Cause of the new failure, by source.** The import was added by #9078 (`4f35088d`, merged 2026-12-07 05:45 UTC),
  which moved verl to SGLang 1.0.0 (`pyproject.toml`: `sglang==1.0.0`; `727af8a7` still had `sglang==0.5.20`, the
  version this image has). In sglang `v0.5.20`, `python/sglang/srt/utils/auth.py` has seven top-level names
  (`AuthDecision`, `AuthLevel`, `auth_level`, `_get_auth_level_from_app_and_scope`, `app_has_admin_force_endpoints`,
  `decide_request_auth`, `add_api_key_middleware`) and neither helper. A second 1.0-only point follows at weight sync:
  `v0.5.20`'s `entrypoints/http_server.py` has no `/begin_weight_update` or `/end_weight_update` route, which
  `sglang_rollout.py` now calls around every `update_weights` / `_update_weights_delta` (note: `ServerArgs` in v0.5.20
  *does* declare `api_key` and `admin_api_key`, moved to `arg_groups/fields/serving.py:155,159`). So this is not a
  one-import gap.
- **For this fix, by source.** In sglang `v1.0.0`, `init_npu_backend` is at
  `python/sglang/srt/hardware_backend/npu/utils.py:231`, wrapped in `_call_once`, and still sets
  `torch.cuda.is_available = lambda: False` (lines 250-251). The call this branch adds stays valid on v1.0.0.
- **The branch.** Fork head `2fbeb85a` has `d8814ac5` for its parent. `git range-diff` against `75242ac8` reports `!`:
  the `async_sglang_server.py` hunk adds the same lines (`import ..., is_npu_available` and the ten-line block), with
  context changed by #9078 (blob `237b26e7…`; `main` has `083eb542…`). Right after the rebase the branch's own test
  failed with `NameError: name 'secrets' is not defined`, because #9078 made `launch_server` call
  `secrets.token_urlsafe(32)` and removed `apply_sglang_envs_patch`, `default_moe_runner_backend` and the version
  check. The test now passes `secrets` and no longer passes those three (blob `fad7afc4…`, was `aea70faa…`).
- **Run here on `2fbeb85a`** (Python 3.14.4, `pytest 9.2.0`, `ruff 0.12.2`, `mypy 1.17.0`, no torch, no SGLang):
  the test file, 2 passed; with `test_pd_contracts_on_cpu.py` and `test_multi_pd_contracts_on_cpu.py`, 198 passed.
  The same test in a worktree at `main` `d8814ac5`: 1 failed (`['ServerArgs'] == ['init_npu_backend', 'ServerArgs']`),
  1 passed. `ruff check`, `ruff format --check`, `mypy` and `py_compile` on both files: clean. `check_license`,
  `check_device_api_usage`, `check_import_boundaries` (323 files), `validate_structure`: exit 0. The PR gate on the
  edited body: both scripts accept.
- **Upstream.** No PR exists from the branch (search API, `head:ci-fix/sglang-npu-init-before-server-args`: 0). Of the
  51 open PRs matching `nightly_ci_ascend`, `special_npu`, `unquant`, `26032`, `nightly_ascend` or `ascend sglang`,
  three touch `async_sglang_server.py`: #7483, #8387 and #8962, none for this.
- **Not established.** Whether the launch crash this branch fixes exists on SGLang 0.5.20 or 1.0.0. No job has reached
  the launch on the new image. **Recommendation for the reviewer:** do not open this PR on the strength of the old logs
  alone; wait for a log that gets past the import without the fix and shows the crash, or drop the branch if it passes.
- **Not repeated:** the full pre-commit suite, anything on NPU.
