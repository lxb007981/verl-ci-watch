> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.

### What does this PR do?

Fixes an `AttributeError` that `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` hit at its first log-prob computation on
Dec 1 and Dec 2, after #8926 enabled `use_fused_kernels` by default.

`_ensure_ascend_triton_driver` in `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py` reads
`triton.runtime.driver._active` outside its `try` block (introduced by #8888). Upstream Triton 3.5+ keeps the
selected driver there. triton-ascend 3.2.x does not: its `DriverConfig` has a public `active` that is bound to a
lazy default in `__init__`, and no `_active`. On that stack the first call raises, on all eight ranks:

```
File "/__w/verl/verl/verl/utils/kernel/linear_cross_entropy/triton/lce_asc.py", line 114, in _ensure_ascend_triton_driver
    if _triton_driver is None or _triton_driver._active is not None:
                                     ^^^^^^^^^^^^^^^^^^^^^^^^
AttributeError: 'DriverConfig' object has no attribute '_active'
```

(The path is the one the job logged before #8978. The file is now under `verl/workers/kernel/`, and this line is
unchanged there, at line 115; #9009 and #9106 have since changed the rest of the file.)

Called from `engine_workers.py:781 compute_log_prob` (the reference model) -> `dense_common.py:282
forward_with_triton_backend` -> `lce_asc.py:601 efficient_entropy_forward` -> `:128 _get_npu_core_counts`.

The first failing night, job [142870188844](https://github.com/verl-project/verl/actions/runs/46711019642/job/142870188844)
(2026-12-01 18:07 UTC, `main` `ad1bc168`, image `latest-sglang-a3-ubuntu`: Python 3.11.14, `triton 3.5.0`,
`triton_ascend 3.2.2`, `torch_npu 2.8.0.post2`), seven minutes in, on all eight ranks. The job passed the night
before on the same image and the same five package versions
([142066120846](https://github.com/verl-project/verl/actions/runs/46480479495/job/142066120846), `main` `d831e7e4`).
I diffed the two resolved trainer configs. On the log-prob path they differ in one respect: `use_fused_kernels:
False` / `impl_backend: torch` became `True` / `auto`. The rest of the diff is a Ray env var that #8926 also adds
(`RAY_EXPERIMENTAL_NOSET_ASCEND_RT_VISIBLE_DEVICES=1`, `verl/plugin/platform/platform_npu.py`), new rollout fields
at their defaults (#8686), the host-dependent `VERL_TRAINING_WORKER_OMP_NUM_THREADS` and the experiment name. The
same code ran 15/15 steps the same night on the vLLM A3 image (`triton 3.6.0`, `triton_ascend 3.6.0.post2`), where
this read does not raise.

The job failed the same way again the next night, on `main` `45251090`:
[143656591543](https://github.com/verl-project/verl/actions/runs/46935676387/job/143656591543), same frames and same
error on eight ranks, training step exit code 1 at 2026-12-02 18:15:33 UTC.

**On Dec 3, Dec 4, Dec 5 and Dec 6 the job failed earlier and did not reach this code.** After #8978 (`67507893`) the
SGLang server dies at launch, because SGLang resolves its device as `cuda`
([144480421543](https://github.com/verl-project/verl/actions/runs/47170006155/job/144480421543),
[145254228217](https://github.com/verl-project/verl/actions/runs/47393911020/job/145254228217),
[145772176966](https://github.com/verl-project/verl/actions/runs/47551551561/job/145772176966),
[146188068081](https://github.com/verl-project/verl/actions/runs/47682981966/job/146188068081)). That has its own
fix, `ci-fix/sglang-npu-init-before-server-args`. Both are needed for the job to pass; they touch different files.
**On Dec 7 it failed earlier still.** The image moved to the CANN 9.1.0 one (SGLang v0.5.20) and #9078 moved
verl to SGLang 1.0.0 APIs, so the job now dies at rollout-class import (after the ref and actor FSDP2 engines build,
before any rollout server is launched or step runs):
[146864555093](https://github.com/verl-project/verl/actions/runs/47886402831/job/146864555093) (2026-12-07 18:05 UTC,
`main` `8fe1cc2a`), `ImportError: cannot import name 'admin_auth_headers' from 'sglang.srt.utils.auth'`. That is not
addressed by either branch.
This defect is still on `main` (`d8814ac5`): #8978 moved the file without changing it, and #9009 and #9106 later
changed the rest of the file but left this guard as it was (lines 113-134). The guard is the only code in `verl/` that
reads Triton's driver selection, and `requirements-npu.txt` still pins `triton-ascend==3.2.2`.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:pr is:open "linear cross entropy" in:title](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+%22linear+cross+entropy%22+in%3Atitle),
  [is:open DriverConfig](https://github.com/verl-project/verl/issues?q=is%3Aopen+DriverConfig),
  [is:open lce_asc](https://github.com/verl-project/verl/issues?q=is%3Aopen+lce_asc).
  None touches this guard. #8378 and #8864 edit the pre-split single-file `linear_cross_entropy.py`. Not a duplicate.
  (Searched again on 2026-12-05 and on 2026-12-07 for the guard, for `DriverConfig` and for `lce_asc`, with the same
  result. On 2026-12-08 the file lists of the 51 open PRs matching `nightly_ci_ascend`, `special_npu`, `unquant`,
  `26032`, `nightly_ascend` or `ascend sglang` were read: none touches `lce_asc.py`.)
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[hardware, training_utils] fix: accept the triton-ascend 3.2 driver config in the Ascend LCE kernel`
  - No API change, so no `[BREAKING]`.

### Test

**Nothing was run on NPU, and this fix is not validated on NPU.** It was derived from the job logs above and from
the upstream Triton sources. The CPU tests below check the guard's control flow against stand-ins of the two
`DriverConfig` layouts; they do not compile or run a Triton kernel.

CPU-only, on commit `562baac9` (rebased onto `main` `acaee214` on 2026-12-05; earlier `69a61625` on `67507893`
and `1db47abe` on `45251090`; Python 3.14, `torch 2.15.0+cpu`, `pytest 9.2.0`, no Triton installed), run from the
repo root. On 2026-12-07 the branch was rebased onto `main` `727af8a7` as `024ed2ea`, with an identical patch. On that
commit the pytest file was **not** repeated. The guard was run on its own, without torch, against the same six stand-in
layouts (6 pass; with `main`'s file the triton-ascend 3.2 case fails with the `AttributeError` above), and the `ruff`,
`mypy`, `py_compile`, license, structure, import-boundary, device-API and PR-title lines below were repeated, as was
the PR-description check on this text.

On 2026-12-08 the branch was rebased onto `main` `d8814ac5` as `c9fcbf66`, again with an identical patch
(`git range-diff` `=`). `lce_asc.py` had changed on `main` in between (#9106), everywhere but this guard. The pytest
file was again **not** repeated. The guard was cut out with `ast` and run without torch against five stand-in layouts:
all five pass on `c9fcbf66`; with `main`'s file the two triton-ascend 3.2 layouts raise the `AttributeError` above and
the other three pass. On `c9fcbf66` the `ruff`, `mypy`, `py_compile`, license, device-API, import-boundary, structure,
PR-title and PR-description lines were repeated.

```bash
python -m pytest -q -p no:cacheprovider \
  tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py
# 6 passed
```

With only `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py` put back to `main`'s version: `1 failed,
5 passed`. The failure is `test_guard_accepts_the_triton_ascend_32_driver_config`, at `lce_asc.py:115`, with
`AttributeError: 'LegacyDriverConfig' object has no attribute '_active'. Did you mean: 'active'?`. The five tests
that pin the existing behaviour on the newer layout pass on both versions.

```bash
ruff check --no-cache verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py \
  tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py         # All checks passed!
ruff format --check --no-cache <the same two files>                                      # 2 files already formatted
mypy <the same two files>                                                                # Success: no issues found in 2 source files
python -m py_compile <the same two files>
python tests/special_sanity/check_license.py --directories tests/utils/kernel/linear_cross_entropy
python tests/special_sanity/validate_structure.py                                        # Tests folder structure looks good
python tests/special_sanity/check_import_boundaries.py --directory ./verl               # passed across 323 files
python tests/special_sanity/check_pr_title.py    # with PR_TITLE set to the title above: PR title is valid
```

`ruff 0.12.2` and `mypy 1.17.0`, the versions pinned in `.pre-commit-config.yaml`. The mypy line is worth little
here: `pyproject.toml` sets `ignore_errors = true` under `[tool.mypy]` and lifts it for three other modules, so for
these two files mypy only checks that they parse.

**Not run:** the full `pre-commit run --all-files`, the `cpu_unit_tests` workflow (the new file matches its
`tests/**/test_*_on_cpu.py` pattern), and anything on NPU.

**The NPU check is the nightly job itself:** `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` in the 18:05 UTC wave of
`.github/workflows/nightly_ascend.yml`. It cannot reach this code until verl `main` and the image agree on a SGLang
version (the import failure described above) and the SGLang launch is fixed too. Then it should get past the reference
model's `compute_log_prob` and log `Training Progress: 100%|██████████| 1/1`.

**What this change does not establish.** It removes the crash at the driver guard and nothing else. The `lce_asc`
kernels have only been seen to run on `triton 3.6.0` / `triton_ascend 3.6.0.post2` / `torch_npu 2.10.0.post7`.
Whether they compile and run on `triton 3.5.0` / `triton_ascend 3.2.2` / `torch_npu 2.8.0.post2` is unknown.
`torch.npu.get_device_properties()` should expose `cube_core_num` / `vector_core_num` on that `torch_npu`: read from
source and not run on the device, torch_npu's 2.8.0 line has carried both in `NPUDeviceProp` since `Ascend/pytorch`
commit `4145d84c9a` (2025-07-28), and the image's build is later.
If the job fails further along with this change, the alternatives are to make the kernels work on the older stack,
or to run the SGLang nightly jobs with `actor_rollout_ref.model.use_fused_kernels=False`. Moving them to the CANN
9.1.0 image is not one: that image installs the same Triton pair (next paragraph). I did not prepare any of those:
each would be a guess without a run to read.

**The image has changed, and nothing here was run on the new one.** #8955 moved the CANN 9.1.0 SGLang image onto the
`latest-sglang-a3-ubuntu` tag on Quay on 2026-12-07, and the mirror the nightly pulls from served it by the 17:08 UTC
wave. The 2026-12-07 18:05 UTC job prints CANN 9.1.0 and, from `pip list`: sglang 0.5.20, `torch_npu 2.10.0.post6`,
`triton 3.5.0`, `triton_ascend 3.2.2`, on Python 3.12.13. The Triton pair did not change: the image's build log shows
`Collecting triton-ascend==3.2.2 (from -r requirements-npu.txt (line 23))` and `Collecting triton==3.5.0`, because
`Dockerfile.ascend.sglang_9.1.0_a3` installs this repository's `requirements-npu.txt`. So this `AttributeError` is
expected there too (from the pin and the source; not run), and the guard this PR fixes is still wrong for the
`triton-ascend==3.2.2` that `requirements-npu.txt` pins. The job has not reached this code on the new image: it dies
at the import described above.

### API and Usage Example

No API change.

### Design & Code Changes

- `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py`, `_ensure_ascend_triton_driver`:
  - return early when Triton is absent (unchanged behaviour, now its own line);
  - read `_active` where it exists (unchanged behaviour on upstream Triton);
  - otherwise read `active`, which on triton-ascend 3.2.x is already bound to a lazy default. There a driver is
    selected by construction, and that fork's backend discovery skips the nvidia and amd backends, so the default
    can only resolve to the Ascend driver. The helper leaves it alone;
  - `active` is a property on the newer layouts and its lookup runs the default driver selection that this helper
    exists to bypass, so it is read only where `_active` is absent.
- `tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py`: six CPU tests, with stand-ins
  for both layouts. Collected by `cpu_unit_tests.yml`.

Sources read through the GitHub API (not executed): `triton-lang/triton`
`python/triton/runtime/driver.py` at `v3.5.0` and `v3.6.0` (`DriverConfig.__init__` sets `self._active = None`);
`Ascend/triton-ascend` `python/triton/runtime/driver.py` and `python/triton/backends/__init__.py` at `v3.2.1`
(`DriverConfig.__init__` sets `self.active = self.default`; `_discover_backends` skips `nvidia` and `amd`). `v3.2.1`
is the newest tag of that mirror; the image reports `triton_ascend 3.2.2`, and its error message is the one above.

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
