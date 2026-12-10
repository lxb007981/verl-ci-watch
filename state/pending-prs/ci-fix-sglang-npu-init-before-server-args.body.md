> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.
>
> **ON HOLD since 2026-12-10 — do not open a PR from this branch while #9153 is open.** The
> image now has SGLang 1.0.0 and the job fails on the same root cause with a new symptom
> (`SGLang only supports sm75 and above.`). #9153 fixes that by defaulting `device` to `npu`.
> The description below was written against SGLang v0.5.10 and was not updated for v1.0.0.

### What does this PR do?

Fixes a crash at SGLang server launch that `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` has hit since #8978 landed.
On that job every SGLang scheduler now dies while loading the model, four minutes in and before any training step,
on all eight TP workers:

```
File "/sglang/python/sglang/srt/model_executor/model_runner.py", line 507, in initialize
    self.load_model()
File "/sglang/python/sglang/srt/model_executor/model_runner.py", line 1082, in load_model
    if torch.cuda.get_device_capability()[0] < 8:
TypeError: 'NoneType' object is not subscriptable
```

Job [144480421543](https://github.com/verl-project/verl/actions/runs/47170006155/job/144480421543)
(2026-12-03 18:08 UTC, `main` `67507893`, image `latest-sglang-a3-ubuntu`: sglang 0.5.10, `torch_npu 2.8.0.post2`,
`triton 3.5.0`, `triton_ascend 3.2.2`, MindSpeed 0.16.0). The night before, on `main` `45251090` and the same image,
the server came up: [143656591543](https://github.com/verl-project/verl/actions/runs/46935676387/job/143656591543).
It failed the same way the next night on `main` `acaee214`:
[145254228217](https://github.com/verl-project/verl/actions/runs/47393911020/job/145254228217), again on 2026-12-05 on
the same commit: [145772176966](https://github.com/verl-project/verl/actions/runs/47551551561/job/145772176966), and again
on 2026-12-06, the fourth night: [146188068081](https://github.com/verl-project/verl/actions/runs/47682981966/job/146188068081).

**Since the 2026-12-07 waves the job fails earlier, so this crash is no longer reached.** Two things changed before those
waves. #8955 moved `latest-sglang-a3-ubuntu` to the CANN 9.1.0 image, which has SGLang v0.5.20 and `torch_npu
2.10.0.post6`, and the mirror the nightly pulls from picked it up. And #9078 (`4f35088d`, merged 2026-12-07 05:45 UTC)
adapted verl's SGLang integration to SGLang 1.0.0 while the image stayed on v0.5.20. The job now dies at
`verl/workers/rollout/sglang/http_server_engine.py:62`, before any server is launched:
[146864555093](https://github.com/verl-project/verl/actions/runs/47886402831/job/146864555093) (2026-12-07 18:05 UTC,
`main` `8fe1cc2a`), `ImportError: cannot import name 'admin_auth_headers' from 'sglang.srt.utils.auth'`. That is a
different defect, not addressed here. Whether the launch crash above recurs on the new image once that import works has
**not been observed**. This branch is kept because the condition it removes is still there by source; see Test.

**Cause.** Line 1082 is inside `if self.device == "cuda":`. verl leaves `device` unset, and SGLang infers it with
`get_device()`, which answers `"cuda"` whenever `torch.cuda.is_available()` is true. On Ascend that is true only
after `torch_npu.contrib.transfer_to_npu` has been imported: the shim copies `torch.npu.*` over `torch.cuda.*`, and
on this `torch_npu` `get_device_capability()` returns `None`. SGLang knows this. Its `init_npu_backend()` imports
the shim and re-mocks `torch.cuda.is_available` to `False`, and `model_runner.py` runs it at import on NPU.

Two changes of #8978 meet here:

1. `async_sglang_server.py` no longer imports `sglang_rollout.sglang_rollout`, whose import of
   `sglang.srt.weight_sync.utils` (and through it `model_runner`) was what ran `init_npu_backend()` in the server
   actor. Nothing in the actor's imports runs it any more, so whatever imports the shim first decides the device.
2. `verl/workers/engine/__init__.py` now imports `mindspeed.megatron_adaptor` at package import, and MindSpeed's
   adaptor imports the shim at module level. In the failing run the adaptor runs inside the server actors
   (`start to patch features in megatron adaptor` under the `SGLangHttpServer` pids, 18:11:17 UTC), which it did not
   on Dec 2.

The change calls SGLang's `init_npu_backend()` in `SGLangHttpServer.launch_server` on NPU, right before
`ServerArgs(**args)`. That restores the state the actor was in before #8978, whatever imported the shim earlier.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:open init_npu_backend](https://github.com/verl-project/verl/issues?q=is%3Aopen+init_npu_backend),
  [is:open transfer_to_npu sglang](https://github.com/verl-project/verl/issues?q=is%3Aopen+transfer_to_npu+sglang),
  [is:open get_device_capability](https://github.com/verl-project/verl/issues?q=is%3Aopen+get_device_capability).
  None addresses this. Not a duplicate. (Searched again on 2026-12-05, 2026-12-06, 2026-12-07 and 2026-12-08, with the
  same result. On 2026-12-08 the file lists of the 51 open PRs matching `nightly_ci_ascend`, `special_npu`, `unquant`,
  `26032`, `nightly_ascend` or `ascend sglang` were read: three touch `async_sglang_server.py`, #7483, #8387 and #8962,
  none for this.)
- Related but different: [#8962](https://github.com/verl-project/verl/pull/8962) (open; on 2026-12-07 GitHub reports it
  mergeable with `main`) edits the same `launch_server` to default the attention backend on NPU, in another hunk
  (lines 302-307 against 442-452 here). It does not touch `device`, so it neither fixes nor duplicates this change.
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[rollout, sglang] fix: run SGLang's NPU backend init before building ServerArgs`
  - No API change, so no `[BREAKING]`.

### Test

**Nothing was run on NPU, and this fix is not validated on NPU.** It was derived from the job logs above and from the
SGLang, torch_npu and MindSpeed sources at the versions the image reports.

CPU-only, on commit `2fbeb85a` (rebased onto `main` `d8814ac5` on 2026-12-08; before that `75242ac8` on `727af8a7`,
`3f69526f` on `acaee214` and `0b520f7f` on `67507893`; Python 3.14, `pytest 9.2.0`, no SGLang, no torch_npu, no device).
The source change is the same on every base. The 2026-12-08 rebase moved it across #9078, which reworked the lines
around it: the added block is unchanged and still sits right before `ServerArgs(**args)`. That rebase also made the
test's stand-ins stale, because #9078 removed `apply_sglang_envs_patch`, `default_moe_runner_backend` and the version
check from `launch_server` and added `secrets`. Right after the rebase the test failed with `NameError: name 'secrets'
is not defined`; the test now provides `secrets` and no longer provides the three removed names. Every line below was
run on `2fbeb85a` on 2026-12-08:

```bash
python -m pytest -q -p no:cacheprovider tests/workers/rollout/test_sglang_npu_server_launch_on_cpu.py
# 2 passed
python -m pytest -q -p no:cacheprovider tests/workers/rollout/test_sglang_npu_server_launch_on_cpu.py \
  tests/workers/rollout/test_pd_contracts_on_cpu.py tests/workers/rollout/test_multi_pd_contracts_on_cpu.py
# 198 passed
```

The new file extracts `launch_server` from the source and runs it against stand-ins, the way the neighbouring PD
contract tests do. Against unmodified `main` (`727af8a7`), with only the source file swapped back, the first test
fails (`['ServerArgs'] == ['init_npu_backend', 'ServerArgs']`): `1 failed, 1 passed`.

```bash
ruff check --no-cache verl/workers/rollout/sglang/async_sglang_server.py \
  tests/workers/rollout/test_sglang_npu_server_launch_on_cpu.py       # All checks passed!
ruff format --check --no-cache <the same two files>                     # 2 files already formatted
mypy <the same two files>                                             # Success: no issues found in 2 source files
python -m py_compile <the same two files>
python tests/special_sanity/check_import_boundaries.py --directory ./verl   # passed across 323 files
python tests/special_sanity/validate_structure.py                     # Tests folder structure looks good
python tests/special_sanity/check_pr_title.py    # with PR_TITLE set to the title above: PR title is valid
```

Also run on `2fbeb85a`: `check_license.py`, `check_device_api_usage.py`, `py_compile` of both files, and
`check_pr_description.py` on this text. All exit 0.

`ruff 0.12.2` and `mypy 1.17.0`, the versions pinned in `.pre-commit-config.yaml`. The mypy line is worth little
here: `pyproject.toml` sets `ignore_errors = true` under `[tool.mypy]` and lifts it for three other modules, so for
these two files mypy only checks that they parse.

The new file extracts `launch_server` from the source and runs it against stand-ins, the way the neighbouring PD
contract tests do. Against unmodified `main` (`d8814ac5`), with only the source file swapped back, the first test
fails (`['ServerArgs'] == ['init_npu_backend', 'ServerArgs']`): `1 failed, 1 passed`.

**Not run:** the full `pre-commit run --all-files`, the `cpu_unit_tests` workflow, and anything on NPU.

**The NPU check is the nightly job itself:** `quick_start_qwen3_0_6b_fsdp2_sglang_ascend`, 18:05 UTC wave of
`.github/workflows/nightly_ascend.yml`. The job cannot reach the server launch until verl `main` and the image agree
on a SGLang version (see the first section). Once it does, it should get past the launch. It will then reach the
reference model's first `compute_log_prob`, where it fails on `AttributeError: 'DriverConfig' object has no attribute
'_active'` unless the Ascend LCE driver-guard fix lands too. Both are needed for the job to pass.

**The image has changed, and none of this was run on the new one.** The mirror served the old image (SGLang 0.5.10,
CANN 8.5.0) until at least 04:58 UTC on 2026-12-07 and the new one by the 17:08 UTC wave. The 2026-12-07 18:05 UTC job
prints CANN 9.1.0 and, from `pip list`: sglang 0.5.20, `sgl_kernel_npu 2026.9.0`, `torch 2.10.0`, `torch_npu
2.10.0.post6`, `triton 3.5.0`, `triton_ascend 3.2.2`, on Python 3.12.13. Read from the sources, not executed. On
2026-12-08: in sglang `v1.0.0`, the version verl `main` now pins, `init_npu_backend` is at
`python/sglang/srt/hardware_backend/npu/utils.py:231` and still re-mocks `torch.cuda.is_available` to `False`
(lines 250-251), so the call added here stays valid there. Carried from 2026-12-07, not re-read: in `v0.5.20`
`init_npu_backend` is at the same path with the same re-mock; in torch_npu's torch 2.10.0 line `get_device_capability`
still returns `None` unless `TORCH_NPU_DEVICE_CAPABILITY` is set; and `v0.5.20`'s `model_runner.py` no longer calls it,
so whether a server actor left on the shim still takes the CUDA path there was not traced. **No job has reached the
launch on the new image, so this fix is unobserved there.**

**Not established.**

- Which import brings `verl.workers.engine` into the server actor. The log shows MindSpeed's adaptor running there,
  and that package is the only place in verl that imports it at module level, so the package is imported in the
  actor; a static walk of the actor module's imports and a stubbed import of it did not show how. On 2026-12-05 two
  more possibilities were excluded: a walk that also follows imports nested in functions finds no import-time path
  from the actor module to the package, and unpickling the actor's two constructor arguments in a fresh interpreter
  does not import it either. On 2026-12-06 one more candidate was excluded: the `verl.plugins` entry-point plugins that
  `verl/__init__.py` loads at import. The trainer's main process imports `verl` at 18:06:23-18:06:26 UTC without
  importing the shim, which such a plugin would have done. This change does
  not depend on it. Keeping the training-engine package out of the server actor would be a separate cleanup.
- Side effects of MindSpeed's patches now applying in the server actor. Only the log format of its warnings is
  visible so far, because the actor died at launch.
- SGLang versions without `sglang.srt.hardware_backend.npu` are not guarded. verl pinned `sglang==0.5.20` until
  #9078 and pins `sglang==1.0.0` since; the nightly image has `0.5.20`. v0.5.10, v0.5.20 and v1.0.0 all carry
  `init_npu_backend` at that path with the same re-mock. On an older SGLang on NPU this makes the launch fail with an
  ImportError instead.

### API and Usage Example

No API change.

### Design & Code Changes

- `verl/workers/rollout/sglang/async_sglang_server.py`, `SGLangHttpServer.launch_server`: on NPU
  (`is_npu_available`), call `sglang.srt.hardware_backend.npu.utils.init_npu_backend()` before `ServerArgs(**args)`.
  One conditional block and one import.
- `tests/workers/rollout/test_sglang_npu_server_launch_on_cpu.py`: two CPU tests. The NPU one starts with the shim
  active and asserts that SGLang's init runs before `ServerArgs` and that the device SGLang would infer is `npu`;
  the other asserts the CUDA launch does not touch the NPU backend. Collected by `cpu_unit_tests.yml`.

AI assistance: this branch, its test and this description were prepared by an automated CI-triage agent from job
logs and upstream sources. No human has reviewed the changed lines yet, and nothing here was run on NPU.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff-on-failure --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to [the CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: ...
- [ ] Once your PR is ready for CI, send a message in [the `ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in [the `verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8g-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try the [Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.
