# Pending fix branch — ci-fix/ascend-lce-triton-driver-config

> **STATUS 2026-12-22: unchanged on the fork (`55101a68`), not rebased, not pushed. No PR opened. It still merges cleanly onto `main` after #9403, and #9303 has now landed the image upgrade that #9267 named as the alternative. The decision is still the reviewer's.**
> - The defect is unchanged on `main` `a0e42ac0`: `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py:115` still reads `_triton_driver._active`, and `requirements-npu.txt:23` still pins `triton-ascend==3.2.2`.
> - #9403 (`531dd74a`, merged 2026-12-21 10:49 UTC) changed 397 lines of that file but not this hunk. Read-only check tonight: `git merge-tree --write-tree origin/main 55101a68` reports a clean merge, and `git rev-list --left-right --count origin/main...55101a68` gives 19 for `main` and 1 for the branch.
> - The nightly should no longer be able to hit the failure on either image. #9303 (`c147f560`, merged 2026-12-21 02:01 UTC) moved the SGLang CANN 9.1.0 Dockerfiles to `torch-npu==2.10.0.post7` and `triton-ascend==3.6.0.post2`. The 30B Megatron+SGLang job's pip list reads `torch-npu 2.10.0.post6` / `triton-ascend 3.2.2` on 2026-12-20 ([156304309145](https://github.com/verl-project/verl/actions/runs/50654839372/job/156304309145), log lines 410 and 419) and `2.10.0.post7` / `3.6.0.post2` on 2026-12-21 ([156957709969](https://github.com/verl-project/verl/actions/runs/50853893211/job/156957709969), lines 411 and 420); the vLLM image already read `triton_ascend 3.6.0.post2` on both nights (PPO job logs, line 471). So neither nightly image carries the 3.2 `DriverConfig` layout that raised the `AttributeError`. What is left for this branch is what the 2026-12-16 note said: the default `use_fused_kernels=True` on the stack that `requirements-npu.txt` pins.
> - Both target jobs are green in the 2026-12-21 18:04 UTC wave ([50864929588](https://github.com/verl-project/verl/actions/runs/50864929588)) by GitHub conclusion: `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` [156996333975](https://github.com/verl-project/verl/actions/runs/50864929588/job/156996333975) and `quick_start_qwen3_0_6b_megatron_sglang_ascend` [156996333885](https://github.com/verl-project/verl/actions/runs/50864929588/job/156996333885). Their logs were not read.
> - Upstream re-checked tonight: #9267 merged (2026-12-21 02:01 UTC, as the empty commit `350e098f`); #9002 still open (updated 2026-12-10); no open PR changes the guard.
> - Nothing was re-run tonight: no code changed on the branch.

> **STATUS 2026-12-19: one target job is green for the fourth night on #9189; the other failed tonight on another signature, and neither reached the guard. Not rebased, not pushed. No PR opened.**
> - The 2026-12-18 18:04 UTC wave ran on `main` `f46cf8c2`, run [50356443477](https://github.com/verl-project/verl/actions/runs/50356443477). Both jobs resolved `use_fused_kernels: False`:
>   - `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` ([155346933556](https://github.com/verl-project/verl/actions/runs/50356443477/job/155346933556), job node `xxx.xxx.xxx.181`, pod `10.0.4.28`, driver `26.1.3`, CANN `9.1.0`, `torch_npu 2.10.0.post6`, `triton_ascend 3.2.2`): resolved config `use_fused_kernels: False` (log lines 909, 969, 1346), one training step, GSM8K validation acc 0.3146 before the step and 0.3154 after it (lines 2694, 2819), no `##[error]` in the log. GitHub conclusion success, 45 min 3 s.
>   - `quick_start_qwen3_0_6b_megatron_sglang_ascend` ([155346933269](https://github.com/verl-project/verl/actions/runs/50356443477/job/155346933269), job node `xxx.xxx.xxx.116`, pod `10.0.1.175`, same image): GitHub conclusion failure, 53 min 28 s, **not on this signature**. Its Qwen3.5-2B step died at step 1 when the driver refused a 32 MB page-locked host-memory allocation in `offload_megatron_optimizer` (`aclrtMallocHostWithCfg`, error 207001; verdict INFRA, see `reports/2026-12-19.md`). Both stages resolved `use_fused_kernels: False` (log lines 891, 948, 1334 and 3404, 3461, 3849); the 0.6B step then passed.
>   - Both were green the two nights before as well: [153667160320](https://github.com/verl-project/verl/actions/runs/49867109705/job/153667160320) and [154544098425](https://github.com/verl-project/verl/actions/runs/50121360227/job/154544098425) (Megatron+SGLang), [153667160147](https://github.com/verl-project/verl/actions/runs/49867109705/job/153667160147) and [154544098672](https://github.com/verl-project/verl/actions/runs/50121360227/job/154544098672) (FSDP2+SGLang).
>   - Logs fetched by hand into `data/2026-12-19/logs/extra/<job-id>/job.log`; the line numbers refer to those files.
> - With the fused kernel off, the nightly still does not run `_ensure_ascend_triton_driver`, so it cannot verify this branch.
> - The defect is unchanged. On `main` `f46cf8c2`, `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py:115` still reads `_triton_driver._active` and `requirements-npu.txt:23` still pins `triton-ascend==3.2.2`. The two commits after `7335a578` (#9140 `f46cf8c2`, #9227 `524c8199`) touch neither file; the last commit under `verl/workers/kernel/linear_cross_entropy/` is `73b8661a` (#9014).
> - Upstream re-checked: [#9267](https://github.com/verl-project/verl/pull/9267) open, updated 2026-12-15; [#9002](https://github.com/verl-project/verl/pull/9002) open, updated 2026-12-10.
> - Fork branch unchanged at `55101a68`. `git rev-list --left-right --count origin/main...<branch head>` gives 8 for `main` and 1 for the branch. `git merge-tree --write-tree origin/main <branch head>` on `f46cf8c2` reports a clean merge. The prepared PR body is unchanged and still accurate.
> - Nothing was re-run tonight: no code changed on the branch.

> **STATUS 2026-12-18: both target jobs are green in the nightly for the third night on #9189. Not rebased, not pushed. No PR opened.**
> - The 2026-12-17 18:04 UTC wave ran on `main` `7335a578`, run [50121360227](https://github.com/verl-project/verl/actions/runs/50121360227), and neither job reached the guard:
>   - `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` ([154544098672](https://github.com/verl-project/verl/actions/runs/50121360227/job/154544098672), pod `10.0.2.81`, driver `26.1.3`, CANN `9.1.0`, `torch_npu 2.10.0.post6`, `triton_ascend 3.2.2`): resolved config `use_fused_kernels: False` (log lines 909, 967, 1343), one training step, GSM8K validation acc 0.3169 before the step and 0.3222 after it (lines 2630, 2886), no traceback and no `##[error]` in the log. GitHub conclusion success, 42 min 42 s.
>   - `quick_start_qwen3_0_6b_megatron_sglang_ascend` ([154544098425](https://github.com/verl-project/verl/actions/runs/50121360227/job/154544098425), pod `10.0.4.144`, same image): `use_fused_kernels: False` (log lines 893, 951, 1345, 3307, 3364, 3749), the Qwen3.5-2B stage and then the 0.6B stage, GSM8K validation acc 0.3199 before the second stage's step and 0.3283 after it (lines 5177, 5275), no traceback and no `##[error]` in the log. Success, 54 min 20 s.
>   - Logs fetched by hand into `data/2026-12-18/logs/extra/<job-id>/job.log`; the line numbers refer to those files.
> - The defect is unchanged. On `main` `7335a578`, `lce_asc.py:115` still reads `_triton_driver._active` and `requirements-npu.txt:23` still pins `triton-ascend==3.2.2`. The five commits after `fa48fb09` (#9210, #9105, #9229, #9254, #9326) do not touch `verl/workers/kernel/`.
> - Upstream re-checked: [#9267](https://github.com/verl-project/verl/pull/9267) open, updated 2026-12-15; [#9002](https://github.com/verl-project/verl/pull/9002) open, updated 2026-12-10. Searches for `_ensure_ascend_triton_driver`, `DriverConfig` and `lce_asc` return no other open PR.
> - Fork branch unchanged at `55101a68`; the compare API shows it ahead 1, behind 6 of `main`. `git merge-tree --write-tree origin/main <branch head>` on `7335a578` reports a clean merge. The prepared PR body is unchanged and still accurate.
> - Nothing was re-run tonight: no code changed on the branch.

> **STATUS 2026-12-17: both target jobs are green in the nightly for the second night on #9189. Not rebased, not pushed. No PR opened.**
> - The 2026-12-16 18:04 UTC wave ran on `main` `fa48fb09`, run [49867109705](https://github.com/verl-project/verl/actions/runs/49867109705), and neither job reached the guard:
>   - `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` ([153667160147](https://github.com/verl-project/verl/actions/runs/49867109705/job/153667160147), pod `10.0.4.180`, driver `26.1.3`, `sglang 1.0.0`, `triton_ascend 3.2.2`): resolved config `use_fused_kernels: False` / `impl_backend: auto` (log lines 899/910, 957), four hybrid pool servers up (line 2306), GSM8K validation acc 0.3154 (line 2717), one training step, no traceback and no `##[error]` in the log. GitHub conclusion success, 44 min.
>   - `quick_start_qwen3_0_6b_megatron_sglang_ascend` ([153667160320](https://github.com/verl-project/verl/actions/runs/49867109705/job/153667160320), pod `10.0.0.15`, same image): `use_fused_kernels: False` (log lines 883/893, 940), the Qwen3.5-2B step and then the 0.6B step (two training steps), GSM8K validation acc 0.3124 (line 5408), no traceback and no `##[error]` in the log. Success, 53 min.
>   - Both were green the night before as well, in the first waves on #9189 ([49610662116](https://github.com/verl-project/verl/actions/runs/49610662116), jobs [152778738930](https://github.com/verl-project/verl/actions/runs/49610662116/job/152778738930) and [152778738502](https://github.com/verl-project/verl/actions/runs/49610662116/job/152778738502), `main` `91b5caeb`; conclusions only, logs not read). No report covered the 2026-12-15 waves: they fell after the window of the 2026-12-16 report ended.
> - That is prediction (a) of 2026-12-16, observed. Prediction (b) stands: with the fused kernel off, the nightly does not run `_ensure_ascend_triton_driver`, so it cannot verify this branch.
> - The defect is unchanged. On `main` `fa48fb09`, `lce_asc.py:115` still reads `_triton_driver._active` and `requirements-npu.txt:23` still pins `triton-ascend==3.2.2`. `fa48fb09` is the only commit after `91b5caeb` (#9269, the TRIAGE loss), and it does not touch `verl/workers/kernel/`.
> - Upstream re-checked: [#9267](https://github.com/verl-project/verl/pull/9267) open, updated 2026-12-15 (head `a96226f5`); [#9002](https://github.com/verl-project/verl/pull/9002) open, updated 2026-12-10. Searches for `_ensure_ascend_triton_driver`, `DriverConfig` and `lce_asc` return no other open PR.
> - Fork branch unchanged at `55101a68`; the compare API shows it ahead 1, behind 1 of `main` (merge base `91b5caeb`). The prepared PR body is unchanged and still accurate: it already leads with #9189 and names no nightly job as the NPU check.
> - Nothing was re-run tonight: no code changed on the branch.

> **STATUS 2026-12-16: rebased onto `origin/main` `91b5caeb` and force-pushed with lease (`d904855a` -> `55101a68`). Still the live failure of both quick-start SGLang jobs in the 2026-12-14 18:05 UTC waves, which are the last waves before #9189 merged. No PR opened.**
> - Failed again on both jobs, `main` `6e278ed7`, run [49355893597](https://github.com/verl-project/verl/actions/runs/49355893597), after all four SGLang servers came up and the GSM8K validation finished:
>   - `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` ([151889478752](https://github.com/verl-project/verl/actions/runs/49355893597/job/151889478752), pod `10.0.0.203`, driver `26.1.3`, CANN `9.1.0`, `sglang 1.0.0`, `torch_npu 2.10.0.post6`, `triton 3.5.0`, `triton_ascend 3.2.2`): acc 0.3055, then the same `AttributeError` at `lce_asc.py:115` on all 8 ranks (pids `12620`–`12627`, log lines 2484–2567), training step exit code 1.
>   - `quick_start_qwen3_0_6b_megatron_sglang_ascend` ([151889479343](https://github.com/verl-project/verl/actions/runs/49355893597/job/151889479343), pod `10.0.3.14`, same image): acc 0.3306, then the same error on the last-pipeline-stage ranks (pids `12592`–`12595`, PP=2 / TP=2, log lines 3194–3232), training step exit code 1.
> - **Upstream moved after the waves.** [#9189](https://github.com/verl-project/verl/pull/9189) merged 2026-12-15 12:34 UTC (`d1307cae`, by `wucong25`). It adds `actor_rollout_ref.model.use_fused_kernels=False` to both 0.6B quick starts, the 30B script and the new Qwen3.5-2B script. From waves on `main` `d1307cae` or later no nightly job runs the fused kernel on the SGLang image. So (a) these two jobs should stop failing on this signature, and (b) **the nightly can no longer verify this branch**. #9189 does not touch `lce_asc.py`.
> - Open [#9267](https://github.com/verl-project/verl/pull/9267) (the 30B script only; all three of its hunks are on `main` since #9189) says the `DriverConfig._active` issue "will be addressed separately via upgrading `triton-ascend` in the image". No open PR changes `lce_asc.py:115` (searched tonight for `_ensure_ascend_triton_driver`, `DriverConfig` and `lce_asc`); #9002 is still open and still edits only the backward.
> - **What is left for this branch:** the default `use_fused_kernels=True` on the stack verl pins. `requirements-npu.txt:23` still reads `triton-ascend==3.2.2`, `lce_asc.py:115` still reads `_triton_driver._active`, and the guard is still the only code under `verl/` and `tests/` that reads Triton's driver selection (`git grep` on `91b5caeb`). Whether to open this PR at all is the reviewer's call: the alternatives are the pin and image upgrade named in #9267, or leaving the fused kernels off in the scripts.
> - Re-verified on `55101a68` (CPU only, Python 3.14.4; this runner has no `torch`, `pytest`, `triton`, `ruff` or `mypy`; **not run on NPU**):
>   - `git range-diff 6e278ed7..d904855a origin/main..55101a68` reports `=`. The compare API shows the fork branch ahead 1, behind 0 of `main`.
>   - `python3 -I -m py_compile` clean on both files; `git diff --check origin/main...HEAD` clean; `check_license.py` on the two touched directories clean (8 files); `check_import_boundaries.py --directory verl --check-unused-whitelist` passed across 330 files (12/12).
>   - The guard, cut out with `ast` and run against six stand-in driver layouts (`work/scratch/lceguard_20261216.py`, stdlib only, not the pytest file): `origin/main` `91b5caeb` raises the CI's `AttributeError` on both triton-ascend 3.2 layouts and behaves as before on the other four; `55101a68` returns on all six and is identical to `d904855a` on every layout. On the four layouts that do not use the 3.2 `DriverConfig` it selects exactly what `main` selects.
> - Not repeated tonight: the branch's pytest file, `ruff`, `mypy`, the pre-commit suite, the PR-gate scripts. The 2026-12-05 results stand for this patch. By reading `check_pr_title.py` on `91b5caeb`, the title's modules (`hardware`, `training_utils`) and type (`fix`) are still allowed.
> - The prepared PR body is rewritten for the new situation: it leads with #9189 and no longer names a nightly job as the NPU check.
> - The commit message body predates the CANN 9.1.0 image and the Megatron observation (it says "every FSDP run on the CANN 8.5 SGLang A3 image" and cites job 142870188844). It was left as it is to keep the patch identical; whoever opens the PR may amend it.
> - This is the first report on these waves: no run carried the 2026-12-15 label. Each counter in `state/seen-failures.json` was moved once.

> **STATUS 2026-12-14 (second run of the day): re-rebased onto `origin/main` `6e278ed7` and force-pushed with lease (`885bd278` -> `d904855a`). Still the live failure of both quick-start SGLang jobs.**
> - Identical patch (`git range-diff 10a69d39..885bd278 origin/main..d904855a` reports `=`). `origin/main` moved by two commits after the first run: #9187 (`0eae19d5`, A3 baseline paths in `nightly_ascend.yml`) and #9234 (`6e278ed7`, a test license header). Neither touches `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py`, `requirements-npu.txt:23` or the two quick-start scripts, and `lce_asc.py:115` on `6e278ed7` still reads `_triton_driver._active`.
> - Re-verified on `d904855a` (CPU only, Python 3.14.4, no torch/pytest/ruff/mypy on this runner; **not run on NPU**): `python3 -I -m py_compile` clean on both files; `git diff --check origin/main...HEAD` clean; `tests/special_sanity/check_license.py` clean on the two touched directories; `tests/special_sanity/check_import_boundaries.py` passed across 330 files (12/12 whitelist rules exercised). The guard, cut out of each revision with ast and run against five stand-in driver layouts (stdlib only): the triton-ascend 3.2 layout raises `AttributeError: ... has no attribute '_active'` on `origin/main` `6e278ed7` and returns without selecting a driver on the branch; the other four layouts (no Triton, upstream unselected, upstream selected, upstream unselected with an inactive Ascend backend) behave identically on both.
> - triton-ascend `python/triton/runtime/driver.py` read tonight at tag `v3.2.1` (the newest 3.2.x tag; the image's 3.2.2 has no tag there): `DriverConfig.__init__` sets `self.active = self.default`, a `LazyProxy`; there is no `_active`.
> - Upstream unchanged: open PR [#9189](https://github.com/verl-project/verl/pull/9189) (head `b82c3471`, updated 2026-12-14 07:11 UTC; `license/cla` pending and its `pre-commit (3.12)` check failing) adds `use_fused_kernels=False` to the three SGLang nightly scripts and does not touch `lce_asc.py`; open PR [#9002](https://github.com/verl-project/verl/pull/9002) edits `lce_asc.py` only inside `efficient_entropy_backward` (from line 1222 on).
> - `state/seen-failures.json` counters were not moved by this second run: the first run had already recorded tonight's job ids ([151177166120](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166120), [151177166192](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166192)).
> - The prepared PR body (`ci-fix-ascend-lce-triton-driver-config.body.md`) has its Test section updated to `d904855a`.

> **STATUS 2026-12-14 (first run of the day): UNMASKED AND FAILING LIVE ON BOTH QUICK-START SGLANG JOBS (FSDP2 + MEGATRON). Rebased onto `origin/main` `10a69d39` and force-pushed with lease (`885bd278`).**
> - `#9153` (`5cae9ee9`, merged 2026-12-13 13:17 UTC) fixed the `sm75` SGLang server-launch failure before the 2026-12-13 18:05 UTC wave (`main` `9cd40aac`, run [49144592378](https://github.com/verl-project/verl/actions/runs/49144592378)). Both quick-start SGLang jobs launched all 4 SGLang 1.0.0 servers cleanly, completed the full 1,319-prompt GSM8K initial validation (`val-core/openai/gsm8k/acc/mean@1: 0.3161485974222896`, 0 failures), generated step 1 rollout, and then crashed in `WorkerDict.actor_rollout_ref_compute_log_prob()` at `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py:115` with `AttributeError: 'DriverConfig' object has no attribute '_active'. Did you mean: 'active'?`:
>   - `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` ([151177166120](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166120), pod `10.0.4.175`, driver `26.1.3`, CANN `9.1.0`, `sglang 1.0.0`, `torch_npu 2.10.0.post6`, `triton 3.5.0`, `triton_ascend 3.2.2`): all 8 ranks (pids `12688`–`12695`, log lines 2539–3255), training step exit code 1.
>   - `quick_start_qwen3_0_6b_megatron_sglang_ascend` ([151177166192](https://github.com/verl-project/verl/actions/runs/49144592378/job/151177166192), pod `10.0.0.42`, driver `26.1.3`, CANN `9.1.0`, `sglang 1.0.0`, `megatron-bridge 0.5.0+fcbb603`, `torch_npu 2.10.0.post6`, `triton 3.5.0`, `triton_ascend 3.2.2`): all 4 last-pipeline-stage ranks (pids `12507`–`12510`, PP=2 / TP=2 / DP=2, log lines 3009–3512), via `model_forward_fused.py:204` -> `:160` -> `fused_lm_head.py:377` -> `lce_asc.py:632` -> `:135` -> `:115`, training step exit code 1.
> - Commit `885bd278` on `origin/main` `10a69d39` (was `e4bae91f` on `8ab98b9b`), identical patch (`git range-diff` `=`). `lce_asc.py` did not change between `8ab98b9b` and `10a69d39`; `requirements-npu.txt:23` still pins `triton-ascend==3.2.2`.
> - Upstream context: open PR [#9189](https://github.com/verl-project/verl/pull/9189) (updated 2026-12-14 07:11 UTC, head `b82c3471`, CLA currently unsigned) works around this in the three SGLang nightly scripts by adding `actor_rollout_ref.model.use_fused_kernels=False`. No open PR fixes `lce_asc.py:115` (`#9002` touches `lce_asc.py` for frozen LM-head gradients only). This branch fixes the underlying defect so default `use_fused_kernels=True` works on `triton-ascend==3.2.2`.
> - Re-verified on `885bd278` (CPU-only, Python 3.14.4, no torch/pytest/ruff/mypy on this runner; **not run on NPU**): `python3 -m py_compile` clean on both files; `git diff --check` clean; `check_license.py` clean; `check_import_boundaries.py` passed across 330 files; AST-extracted `_ensure_ascend_triton_driver` run against all 6 stand-in cases passed 6/6 on `885bd278` and failed `legacy_32` on `origin/main` `10a69d39` with the CI `AttributeError`.

> **STATUS 2026-12-12: unchanged (not rebased, not pushed). Confirmed on real A3 NPUs by upstream #9189's author;
> `lce_asc.py:115` is still unfixed on `main`.**
> - The job still dies earlier on `sm75` ([150189448206](https://github.com/verl-project/verl/actions/runs/48843484404/job/150189448206)),
>   so this guard was not reached in nightly CI.
> - In [#9189](https://github.com/verl-project/verl/pull/9189) (updated 2026-12-11 12:40 UTC), the author reports that
>   with #9153 alone both 0.6B SGLang jobs passed rollout init and then failed in fused linear cross-entropy accessing
>   Triton's `DriverConfig._active` in the CI image. #9189 works around it in the three SGLang nightly scripts by adding
>   `actor_rollout_ref.model.use_fused_kernels=False`.
> - No open PR touches `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py`, where line 115 on `origin/main`
>   `bb7ae42a` still reads `_triton_driver._active` outside `try`. This branch (`e4bae91f`) therefore stays relevant as
>   the underlying fix in `lce_asc.py` so `use_fused_kernels=True` works on CANN 9.1.0 / `triton 3.5.0`.

> **STATUS 2026-12-10: rebased and force-pushed with lease; the defect is still on `main`, still not observed.**
> - Commit `e4bae91f` on `main` `8ab98b9b` (was `c9fcbf66` on `d8814ac5`), identical patch (`git range-diff` `=`). #9146
>   (`6b7718cb`) rewrote `lce_asc.py` in between and left this guard as it was (`main` lines 113-124). No PR was opened.
> - Not rebased on 2026-12-09 (that run hit its time budget).
> - The job again fails earlier, in the SGLang scheduler:
>   [148537794914](https://github.com/verl-project/verl/actions/runs/48369580116/job/148537794914). The image now has
>   SGLang 1.0.0 (#9134); the server resolves `device` to `cuda` and every scheduler dies in `load_model` with
>   `SGLang only supports sm75 and above.` Open #9153 fixes that. This guard was not reached.
> - Re-run tonight on `e4bae91f`, a runner without torch, pytest, `ruff` or `mypy`: `py_compile` on both files, clean.
>   The stand-in guard run, the linters and the pytest file were **not** repeated; the 2026-12-08 results stand for
>   `c9fcbf66`, and the patch is byte-identical.

> **STATUS 2026-12-08: rebased and force-pushed with lease; the defect is still on `main`, still not observed (fifth night).**
> - Commit `c9fcbf66` on `main` `d8814ac5` (was `024ed2ea` on `727af8a7`), identical patch (`git range-diff` `=`). #9106
>   rewrote most of `lce_asc.py` on `main` in between and left this guard as it was (lines 113-134). No PR was opened.
> - The image moved to the CANN 9.1.0 one (SGLang 0.5.20), with the same `triton 3.5.0` / `triton_ascend 3.2.2`. The job
>   dies earlier than before, at an import that needs SGLang 1.0.0 (#9078 against the image's v0.5.20):
>   [146864555093](https://github.com/verl-project/verl/actions/runs/47886402831/job/146864555093).
> - Re-run on `c9fcbf66` without torch: the guard passes five stand-in layouts; `main`'s file fails the two
>   triton-ascend 3.2 layouts with the CI's `AttributeError`. `ruff`, `mypy`, `py_compile`, four hooks and the PR gate
>   were repeated. Details under "Re-verification of 2026-12-08" at the end of this record.

> **STATUS 2026-12-07: rebased and force-pushed with lease; the defect is still on `main`, still not observed (fourth night).**
> - Commit `024ed2ea` on `main` `727af8a7` (was `562baac9` on `acaee214`), identical patch (`git range-diff` `=`). Two
>   commits landed in between, #8955 and #9029; neither touches this file or anything under `verl/` or `tests/`. No PR
>   was opened.
> - The job again failed earlier, at the SGLang launch:
>   [146188068081](https://github.com/verl-project/verl/actions/runs/47682981966/job/146188068081). It still runs with
>   the fused kernel on, so it will reach this guard once that launch is fixed.
> - Re-run tonight on `024ed2ea`: the guard against the test's stand-in layouts (branch 6 of 6, `main` 5 of 6 with the
>   CI's `AttributeError`); `ruff` check and format, `mypy`, `py_compile`, the import-boundary, structure, license and
>   device-API hooks. The pytest file was not repeated (it needs torch).
> - **The stack this defect needs is about to leave the nightly image.** #8955 moved the CANN 9.1.0 SGLang image onto the
>   `latest-sglang-a3-ubuntu` tag on Quay (02:43 UTC, Dec 7); the mirror the nightly pulls from still served the old image at
>   04:04 UTC. Details in the last section.

> **Second run of 2026-12-07, correcting the bullet above:** the stack does not leave the nightly image. The CANN 9.1.0
> image installs `triton 3.5.0` / `triton_ascend 3.2.2` from `requirements-npu.txt:23` (read from its build log). This fix
> stays needed. Details in the last section.

> **STATUS 2026-12-06: unchanged; the defect is still on `main`, still not observed (third night).**
> - `origin/main` did not move since 2026-12-05, so the commit stays `562baac9` on `acaee214` (its parent; ahead 1,
>   behind 0). Nothing was pushed, and no PR was opened.
> - The job again failed earlier, at the SGLang launch
>   ([145772176966](https://github.com/verl-project/verl/actions/runs/47551551561/job/145772176966)). It still runs with
>   the fused kernel on, so it will reach this guard once that launch is fixed.
> - The guard was re-run tonight against the test's stand-in layouts, without torch: `main` fails the triton-ascend 3.2
>   layout with the CI's `AttributeError` and passes the other five; the branch passes all six. The pytest file was not
>   repeated. Details under "Re-verification of 2026-12-06" at the end of this record.

> **STATUS 2026-12-05: rebased again and force-pushed with lease; the defect is still on `main`, still not observed.**
> - #9009 (`a36088ec`) landed in between and changed `triton/lce_asc.py` by 217 lines. The defect line is
>   unchanged, now at `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py:115`, and the guard is still the only
>   code in `verl/` that touches Triton's driver selection. The commit is `562baac9` on `main` `acaee214`, identical
>   patch (`git range-diff` `=`).
> - The 2026-12-04 waves again did not reach this code: the job fails earlier, at the SGLang launch
>   ([145254228217](https://github.com/verl-project/verl/actions/runs/47393911020/job/145254228217)), which is
>   `ci-fix/sglang-npu-init-before-server-args`. Both branches are still needed.
> - CPU tests re-run on `562baac9`: 6 passed; with `main`'s `lce_asc.py`, 1 failed, 5 passed, at `lce_asc.py:115`.
>   Details under "Re-verification of 2026-12-05" at the end of this record.

> **STATUS 2026-12-04: rebased and force-pushed with lease; the job now fails earlier, on a different defect.**
> - #8978 landed and moved the file. The commit is `69a61625` on `main` `67507893`: the same hunk at
>   `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py`, and the test now imports that path. `git range-diff`
>   against `1db47abe` differs only in those two path lines. The CPU tests were re-run: 6 passed; on unmodified `main`
>   1 failed, 5 passed, at `lce_asc.py:114` of the new path.
> - **Tonight (2026-12-03 waves) the job did not reach this code.** It failed four minutes in, at the SGLang server
>   launch: [144480421543](https://github.com/verl-project/verl/actions/runs/47170006155/job/144480421543). That is
>   `ci-fix/sglang-npu-init-before-server-args`. Both branches are needed for the job to go green; they touch
>   different files. This one was not observed tonight: the "second night" evidence below is from Dec 2.

- **Branch:** `ci-fix/ascend-lce-triton-driver-config` (one commit, `55101a68`, on `origin/main` `91b5caeb`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-lce-triton-driver-config
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-lce-triton-driver-config
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-lce-triton-driver-config.body.md` (no PR opened; rewritten 2026-12-16 after #9189 merged, which stops the nightly from exercising this path)
- **PR title:** `[hardware, training_utils] fix: accept the triton-ascend 3.2 driver config in the Ascend LCE kernel`
- **Prepared:** 2026-12-03 (commit `1db47abe` on `45251090`); **rebased 2026-12-04** onto `67507893` (`69a61625`);
  **rebased 2026-12-05** onto `acaee214` (`562baac9`); **rebased 2026-12-07** onto `727af8a7` (`024ed2ea`);
  **rebased 2026-12-08** onto `d8814ac5` (`c9fcbf66`); **rebased 2026-12-10** onto `8ab98b9b` (`e4bae91f`);
  **rebased 2026-12-14** onto `10a69d39` (`885bd278`), then onto `6e278ed7` (`d904855a`);
  **rebased 2026-12-16** onto `91b5caeb` (`55101a68`)
- **Not run on NPU.** Validation is log analysis plus the CPU checks listed below.

## Target job / run

- Job: `quick_start_qwen3_0_6b_fsdp2_sglang_ascend` (18:05 UTC wave, image `verl:latest-sglang-a3-ubuntu`,
  script `tests/special_npu/quick_start/run_qwen3_0_6b_fsdp2_sglang_ascend.sh`, 8 NPUs, one training step)
- **Failing:** run 46711019642, job 142870188844 (2026-12-01 18:07 UTC, `main` `ad1bc168`, pod 10.0.0.216, driver
  25.5.1) — https://github.com/verl-project/verl/actions/runs/46711019642/job/142870188844. The training step failed
  with exit code 1, seven minutes in, at the reference model's first `compute_log_prob`.
- **Passed the night before, same image:** run 46480479495, job 142066120846 (2026-11-30 18:06 UTC, `main`
  `d831e7e4`), 1/1 step — https://github.com/verl-project/verl/actions/runs/46480479495/job/142066120846
- **Failed again the next night, on `main` `45251090` (the commit this branch is built on):** run 46935676387, job
  143656591543 (2026-12-02 18:07 UTC, pod 10.0.5.27, driver 25.5.1, same six package versions, `use_fused_kernels:
  True` / `impl_backend: auto`). Same frames (`lce_asc.py:601` -> `:128` -> `:114`) and the same error on eight ranks
  (pids 16082-16089); training step exit code 1 at 18:15:33 UTC, 6 min 56 s into the step —
  https://github.com/verl-project/verl/actions/runs/46935676387/job/143656591543. Read after the analysis, through the
  per-job logs API (the run was still in progress). So the defect is observed on current `main`.

## Signature

`quick_start_qwen3_0_6b_fsdp2_sglang_ascend::attributeerror-driverconfig-no-_active-at-lce-ascend-triton-driver-guard`

## Root cause

`VERL_BUG`. A latent defect from #8888 (`90b3f11f`, merged 2026-11-30 04:53 UTC), first reached because #8926
(`287c1614`, merged 2026-12-01 06:32 UTC) turned `use_fused_kernels` on by default.

- `verl/utils/kernel/linear_cross_entropy/triton/lce_asc.py` (now `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py`,
  same blob `d595849a…` after #8978), `_ensure_ascend_triton_driver` (line 112) reads
  `_triton_driver._active` at line 114, outside the function's `try` block. `_triton_driver` is whatever
  `from triton.runtime import driver` yields.
- Upstream Triton 3.5.0 and 3.6.0 (`python/triton/runtime/driver.py`): `driver = DriverConfig()` and
  `DriverConfig.__init__` sets `self._active = None`. The read is valid there.
- triton-ascend 3.2.x (`Ascend/triton-ascend` at `v3.2.1`, `python/triton/runtime/driver.py`):
  `DriverConfig.__init__` sets `self.default = LazyProxy(_create_driver)` and `self.active = self.default`. There is
  no `_active`, so the read raises `AttributeError: 'DriverConfig' object has no attribute '_active'`.
- The sglang A3 image carries `triton 3.5.0` / `triton_ascend 3.2.2` (job log lines 364-365) and is the only
  nightly image on that stack. The vLLM A3 image has `triton 3.6.0` / `triton_ascend 3.6.0.post2`; the three FSDP
  jobs on it ran the same code 15/15 steps the same night.
- Why this night: the job's resolved config changed from `use_fused_kernels: False` / `impl_backend: torch`
  (Nov 30, log lines 859/871) to `True` / `auto` (Dec 1, log lines 863/875). I diffed the two resolved configs; the
  other differences are a Ray env var #8926 also adds, new rollout fields at their defaults (#8686), the
  host-dependent OMP thread count and the experiment name. The image is unchanged between the two nights (same
  `sglang`, `torch_npu`, `transformers`, `triton`, `triton_ascend` versions).
- The attribute access is deterministic: every call of `efficient_entropy_forward` on NPU reaches it through
  `_get_npu_core_counts`. The job cannot get past its first log-prob computation on that image until this is fixed.

Evidence, `data/2026-12-03/logs/r46711019642_142870188844_quick_start_qwen3_0_6b_fsdp2_sglang_ascend.log`:
`engine_workers.py:781 compute_log_prob` -> `:467 infer_batch` -> `engine/base.py:148` ->
`engine/fsdp/transformer_impl.py:722` -> `:1598 forward_step` -> `models/transformers/dense_common.py:282
forward_with_triton_backend` -> `linear_cross_entropy/__init__.py:128` -> `triton/lce_kernel.py:102` ->
`lce_asc.py:601` -> `:128 _get_npu_core_counts` -> `:114 _ensure_ascend_triton_driver` (lines 2544-2564). Eight
worker pids (16136-16143) report it. `Training Progress: 0%| 0/1` at line 2566.

## Fix

`69a61625` (`1db47abe` before the 2026-12-04 rebase) — `[hardware, training_utils] fix: accept the triton-ascend 3.2 driver config in the Ascend LCE kernel`

1. `lce_asc.py`, `_ensure_ascend_triton_driver`: return early when Triton is absent; read `_active` where it
   exists (as before); otherwise read `active`. On triton-ascend 3.2.x `active` is already bound to a lazy default,
   so the helper leaves the selection alone. That fork's `_discover_backends` skips the `nvidia` and `amd`
   backends, so the default can only resolve to the Ascend driver.
2. New test `tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py`: six CPU tests with
   stand-ins for both `DriverConfig` layouts. Matches the `tests/**/test_*_on_cpu.py` pattern of
   `.github/workflows/cpu_unit_tests.yml`. Since the rebase it imports `verl.workers.kernel.linear_cross_entropy.triton.lce_asc`.

`active` is deliberately not read where `_active` exists: on the newer layouts it is a property whose lookup runs
the default driver selection that the helper exists to bypass.

## Validation (2026-12-04, CPU only, on the rebased `69a61625`)

Scratch venv inside the watch root (`work/scratch/venv`): Python 3.14.4, `torch 2.15.0+cpu`, `pytest 9.2.0`,
`ray 2.60.1`, `tensordict 0.15.6`, `numpy 2.5.5`, `omegaconf`, `transformers`, no Triton installed.

- `python -m pytest -q -p no:cacheprovider tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py`
  from the repo root: **6 passed**.
- With only `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py` put back to `main`'s blob: **1 failed,
  5 passed**. The failure is `test_guard_accepts_the_triton_ascend_32_driver_config`, at `lce_asc.py:114` of the
  new path, with `AttributeError: 'LegacyDriverConfig' object has no attribute '_active'. Did you mean: 'active'?`.
- `ruff 0.12.2` check and `ruff format --check`, `mypy 1.17.0` (`Success: no issues found in 2 source files`),
  `check_license.py` on the test directory, `validate_structure.py`, `check_import_boundaries.py` (318 files): clean.
- **Not run:** the full pre-commit suite, the `cpu_unit_tests` workflow, and anything on NPU.

## Validation (2026-12-03, on `1db47abe`, before the rebase)

1. `lce_asc.py`, `_ensure_ascend_triton_driver`: return early when Triton is absent; read `_active` where it
   exists (as before); otherwise read `active`. On triton-ascend 3.2.x `active` is already bound to a lazy default,
   so the helper leaves the selection alone. That fork's `_discover_backends` skips the `nvidia` and `amd`
   backends, so the default can only resolve to the Ascend driver.
2. New test `tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py`: six CPU tests with
   stand-ins for both `DriverConfig` layouts. Matches the `tests/**/test_*_on_cpu.py` pattern of
   `.github/workflows/cpu_unit_tests.yml`.

`active` is deliberately not read where `_active` exists: on the newer layouts it is a property whose lookup runs
the default driver selection that the helper exists to bypass.

## Validation (2026-12-03, CPU only, on `1db47abe`)

Scratch venv inside the watch root (`work/scratch/venv`): Python 3.14.4, `torch 2.15.0+cpu`, `pytest 9.2.0`, no
Triton installed.

- `python -m pytest -q -p no:cacheprovider tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py`:
  **6 passed**.
- The same command on unmodified `main` (`45251090`) with the new test file added: **1 failed, 5 passed**. The
  failure is `test_guard_accepts_the_triton_ascend_32_driver_config` at `lce_asc.py:114`,
  `AttributeError: 'LegacyDriverConfig' object has no attribute '_active'. Did you mean: 'active'?`. The five tests
  that pin the behaviour on the newer layout pass on both versions, so that behaviour is unchanged.
- `ruff 0.12.2` check and `ruff format --check`: clean on both files. `mypy 1.17.0`: `Success: no issues found in
  2 source files`. `python -m py_compile`: clean. Versions are the ones pinned in `.pre-commit-config.yaml`.
- `tests/special_sanity/check_license.py` on both directories: 14 files, no assertion.
  `tests/special_sanity/validate_structure.py`: OK.
- **Not run:** the full `pre-commit run --all-files`, the `cpu_unit_tests` workflow, and anything on NPU.

## What is not established

- **Whether the `lce_asc` kernels run on `triton 3.5.0` / `triton_ascend 3.2.2` / `torch_npu 2.8.0.post2`.** They
  have only been seen to run on `triton 3.6.0` / `triton_ascend 3.6.0.post2` / `torch_npu 2.10.0.post7`. This
  change removes the crash at the driver guard and nothing else.
- Whether `torch.npu.get_device_properties()` exposes `cube_core_num` / `vector_core_num` on `torch_npu
  2.8.0.post2` (`lce_asc.py:131` reads both). **Narrowed on 2026-12-05 by the second run, by source:** both fields are
  in every revision of torch_npu's 2.8.0 line since `4145d84c9a` (2025-07-28), and the image's wheel is a later build.
  See "Second run of 2026-12-05" at the end.
- For triton-ascend 3.6 the `_active` layout is inferred from the vLLM-image jobs running this path without the
  error; only upstream Triton `v3.5.0` / `v3.6.0` and triton-ascend `v3.2.1` were read as source.

**The NPU check is the job itself:** `quick_start_qwen3_0_6b_fsdp2_sglang_ascend`, 18:05 UTC wave. It should get
past the reference model's `compute_log_prob` and log `Training Progress: 100%|██████████| 1/1`. If it then fails
further along, the alternatives are to make the kernels work on the older stack, to run the SGLang nightly jobs
with `actor_rollout_ref.model.use_fused_kernels=False` until their image moves to the newer Triton, or to move them
to the CANN 9.1.0 image. None of those was prepared: each would be a guess without a run to read.

## Related upstream

- #8888 — introduced the guard (`git log -S"_triton_driver._active"`), merged 2026-11-30 04:53 UTC.
- #8926 — turned the fused kernels on by default, merged 2026-12-01 06:32 UTC. Its description says hardware
  kernel execution "is delegated to CI".
- Duplicate-work checks (2026-12-03): no issue or PR mentions `DriverConfig`, `lce_asc`, the guard or the job
  name. Open PRs on the fused linear cross entropy (#8864, #8378, #8904, #8441 and others) were listed; #8378 and
  #8864 edit the pre-split single-file `linear_cross_entropy.py` and do not touch this file.
- **Merge order: resolved on 2026-12-04.** #8978 (`4b10abad`, package reorganisation) landed and moved this file to
  `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py` with an unchanged blob (`d595849a…`), so `main` still
  carries the defect. The branch was rebased onto `main` after it: the fix is at the new path and the test imports it.
- **The other fix the same job needs:** `ci-fix/sglang-npu-init-before-server-args` (the SGLang server launch, which
  is what fails first since #8978). Different files; both are needed for the job to pass.
- No PR exists from this branch (`gh pr list --head lxb007981:ci-fix/ascend-lce-triton-driver-config --state all`,
  checked again 2026-12-04). No issue or PR mentions `DriverConfig`, `lce_asc` or the guard (searches repeated
  2026-12-04).

## Re-verification of 2026-12-05

Written by the run of 2026-12-05, after the 2026-12-04 waves, all on `main` `acaee214`.

**Not observed again.** The job fails earlier, at the SGLang server launch, on the other signature: run 47393911020,
job [145254228217](https://github.com/verl-project/verl/actions/runs/47393911020/job/145254228217) (pod `10.0.2.252`,
driver `25.5.1`). The image is unchanged, including the stack this defect needs: `triton 3.5.0` / `triton_ascend 3.2.2`
(log:364-365). The three vLLM-image jobs ran the same code 15/15 steps tonight on `triton 3.6.0` /
`triton_ascend 3.6.0.post2`, as before.

**What changed on `main` since the last rebase, and why the branch is still needed.**

- #9009 (`a36088ec`, "support lm_head bias, logit scaling, and softcap in fused linear_cross_entropy", merged
  2026-12-04 04:05 UTC) changed `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py` by 194 insertions and 23
  deletions. The file's blob on `main` is now `d0d12936`, no longer `d595849a…`.
- The defect line is unchanged and moved from 114 to 115:

```
File "verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py", line 115, in _ensure_ascend_triton_driver
    if _triton_driver is None or _triton_driver._active is not None:
```

- `_ensure_ascend_triton_driver` is still the only code in `verl/` that reads Triton's driver selection
  (`git grep` over `verl/` for `_active`, `runtime.driver`, `driver.active`, `set_active(`, `.is_active(`: hits only in
  this function). #9009 added a cached `_device_core_counts` next to it; `_get_npu_core_counts`, unchanged, still
  calls the guard first.
- `requirements-npu.txt` still pins `triton-ascend==3.2.2` (line 23), the layout without `_active`.

**Rebase.** `69a61625` -> `562baac9` on `acaee214`; `git range-diff` reports the commit `=`. It applied without
conflicts. The fix rewrites the first lines of `_ensure_ascend_triton_driver`; #9009's nearest changes are one
import at the top of the file and the function that follows the guard (it added a cached `_device_core_counts`
there). Pushed with `--force-with-lease` on the old head.

**Tests re-run on `562baac9`**, CPU only, in a venv under `work/scratch/` (Python 3.14.4, `torch 2.15.0+cpu`,
`pytest 9.2.0`, `ray 2.60.1`, `tensordict 0.14.3`, no Triton installed), from the repo root.

- `python -m pytest -q -p no:cacheprovider tests/utils/kernel/linear_cross_entropy/test_lce_asc_triton_driver_on_cpu.py`:
  **6 passed**.
- With only `lce_asc.py` put back to `main`'s blob: **1 failed, 5 passed**. The failure is
  `test_guard_accepts_the_triton_ascend_32_driver_config`, at `lce_asc.py:115`, with
  `AttributeError: 'LegacyDriverConfig' object has no attribute '_active'. Did you mean: 'active'?`.
- `ruff 0.12.2` check and format: clean on both files. `py_compile`: clean.
- `check_import_boundaries.py --directory ./verl`: passed across 319 files. `validate_structure.py`: good.
  `check_license.py --directories tests/utils/kernel/linear_cross_entropy`: no assertion.
  `check_device_api_usage.py --directory ./verl`: every line a success or a whitelisted skip, none a failure.
- **verl's own PR gate, run locally** at `acaee214`: `check_pr_title.py` accepts the prepared title
  (`modules: ['hardware', 'training_utils'], type: fix`); `check_pr_description.py` accepts the prepared body.
- `mypy 1.17.0`: `Success: no issues found in 2 source files`. **Weak evidence, as for the other branch:** verl's
  `[tool.mypy]` sets `ignore_errors = true` except for three unrelated modules, so for these files mypy only checks
  that they parse. The entries above that cite mypy do not say so.
- **Not run:** the full pre-commit suite, the `cpu_unit_tests` workflow, and anything on NPU. In particular the new
  #9009 code paths in this file were not executed.

**Duplicate-work checks, repeated 2026-12-05:** no open PR for `_ensure_ascend_triton_driver` or
`LegacyDriverConfig _active triton_ascend`; no issue or PR for `DriverConfig`. No PR exists from the branch.

## Second run of 2026-12-05: re-verification and additions

A second scheduled run analysed the same night, after the first one had committed. It pushed nothing: the fork head is
still `562baac9`, and `origin/main` is still `acaee214`. Its part of the report is the last section of
`reports/2026-12-05.md`.

- **Same patch, checked another way.** The old commit `69a61625` cannot be fetched by hash from the fork. Through the
  commits API: the test file's blob is `dddc9476…` before and after the rebase, and the `lce_asc.py` hunk is the same
  eleven added and one removed lines, its header moved from line 111 to 112.
- **The guard, executed here without torch.** `_ensure_ascend_triton_driver` was compiled on its own out of `main`'s
  file and out of the branch's file, and run against the stand-in layouts of the branch's own test with a stdlib
  script (`work/scratch/check_lce_guard.py`; not the pytest file). `main`: the triton-ascend 3.2 layout raises
  `AttributeError: 'LegacyDriverConfig' object has no attribute '_active'`, the other five scenarios pass. The branch:
  all six pass. `py_compile`: clean.
- **Addition, by source: the core-count fields exist on that torch_npu.** `Ascend/pytorch` commit `4145d84c9a`
  ("get_device_properties add properties and gracefully handle missing ones", 2025-07-28) added `cube_core_num` and
  `vector_core_num` to `NPUDeviceProp`, as `def_readonly` fields filled from `aclGetDeviceCapability`, in
  `torch_npu/csrc/npu/Module.cpp`. It precedes the 2.8.0rc1 release commit `ae67dca561` (2025-08-07; 23 commits later,
  none apart). The two fields are present at four revisions I read after it: `206549c34f` (2025-11-12),
  `bf63a93b34` (2026-01-08), `a991e2afcd` (2026-01-28) and the tip of branch `v2.8.0`. The image's wheel is a build of
  that branch between 2025-12-05 and 2026-01-08: its `torch.npu.get_device_capability` is still the stub that warns
  (implemented in `ae82892c40`, 2026-01-23), and in its `torch_npu/npu/__init__.py` that warning is on line 488,
  between line 485 at `05d077d01b` (2025-12-05) and line 493 at `bf63a93b34`. So `_device_core_counts` should find its
  attributes on the SGLang image.
- **Still not shown on the device:** that the two values are non-zero on A3 under that driver, and that the kernels
  compile and run on `triton 3.5.0` / `triton_ascend 3.2.2`. The fix removes the crash at the guard and nothing else.
- **The PR body carries this now.** The second half of its "What this change does not establish" paragraph was replaced
  by one sentence with the finding and its basis. The edit is far below the lines `check_pr_description.py` compares.
- **Not repeated:** the pytest file (it needs torch), `ruff`, the hooks, the PR gate, anything on NPU. The first run's
  results above stand.

## Re-verification of 2026-12-06

`origin/main` is still `acaee214`, and the fork head is still `562baac9`, whose parent is `acaee214` (ahead 1, behind
0). Nothing was pushed and no PR was opened. This section covers the 2026-12-05 waves; the report is
`reports/2026-12-06.md`.

- **Not observed for the third night.** The job failed earlier again, at the SGLang launch:
  [145772176966](https://github.com/verl-project/verl/actions/runs/47551551561/job/145772176966), run
  [47551551561](https://github.com/verl-project/verl/actions/runs/47551551561). No counter of this signature was moved.
- **The defect is still on `acaee214`.** `verl/workers/kernel/linear_cross_entropy/triton/lce_asc.py` (blob `d0d12936…`)
  reads `_triton_driver._active` on line 115, outside the `try` block. The branch changes that file only; the SGLang
  launch branch changes `async_sglang_server.py` only.
- **The job still reaches for this code path.** Its resolved config has `use_fused_kernels: True` and
  `impl_backend: auto` (log:857 and 868), and the training engines were built at 18:07:53 (log:1805); only the launch
  crash keeps the job from the reference model's first log-prob pass.
- **The guard, executed again without torch.** `_ensure_ascend_triton_driver` was compiled on its own out of `main`'s
  file and out of the branch's file at `562baac9`, and run against the branch's test's stand-in layouts with a stdlib
  script (`work/scratch/lceguard.py`, written afresh tonight; not the pytest file). `main`: the triton-ascend 3.2 layout
  raises `AttributeError: 'LegacyDriverConfig' object has no attribute '_active'`, the other five scenarios pass. The
  branch: all six pass. `py_compile` of both files at `562baac9`: clean.
- **Image unchanged:** the SGLang A3 image still reports `triton 3.5.0`, `triton_ascend 3.2.2`, `torch_npu 2.8.0.post2`
  (log:353-365 of the job's log).
- **Not repeated:** the pytest file (it needs torch), `ruff`, `mypy`, the hooks, the PR gate, anything on NPU. The
  2026-12-05 results stand for this exact commit. No open PR mentions `lce_asc`.

## Re-verification of 2026-12-07

`origin/main` moved from `acaee214` to `727af8a7` after the waves (#8955 and #9029, both on Dec 7; nine files, all
workflows, Dockerfiles and one doc). The fork head was `562baac9` and is now `024ed2ea`, pushed with
`--force-with-lease`; `git range-diff` reports the commit `=`. This section covers the 2026-12-06 waves; the report is
`reports/2026-12-07.md`.

- **Not observed for the fourth night.** The job failed earlier again, at the SGLang launch:
  [146188068081](https://github.com/verl-project/verl/actions/runs/47682981966/job/146188068081), run
  [47682981966](https://github.com/verl-project/verl/actions/runs/47682981966). No counter of this signature was moved.
- **The defect is still on `727af8a7`.** `lce_asc.py` (blob `d0d12936…`, unchanged since `acaee214`) reads
  `_triton_driver._active` on line 115, outside the `try` block. Nothing under `verl/` changed between `acaee214` and
  `727af8a7`, so the earlier finding stands that the guard is the only code there that reads Triton's driver selection.
  `requirements-npu.txt` is unchanged too and still pins `triton-ascend==3.2.2`.
- **The job still reaches for this code path.** Its resolved config has `use_fused_kernels: True` and
  `impl_backend: auto` (log:858 and 869), and the training engines were built at 18:08:27 (log:1814).
- **The guard, executed again without torch** (`work/scratch/lceguard.py`, written afresh tonight; not the pytest
  file): `_ensure_ascend_triton_driver` was cut out with `ast` of the branch's file and of `main`'s, and run against the
  stand-in layouts of the branch's own test. `main` (`727af8a7`): the triton-ascend 3.2 layout raises
  `AttributeError: 'LegacyDriverConfig' object has no attribute '_active'`, the other five pass. The branch
  (`024ed2ea`): all six pass.
- **Also run tonight on `024ed2ea`**: `py_compile` of both files, clean. `ruff 0.12.2` check: all checks passed;
  `ruff format --check`: 2 files already formatted. `mypy 1.17.0`: `Success: no issues found in 2 source files` (weak
  evidence, as noted above). `check_import_boundaries.py --directory ./verl`: passed across 319 files.
  `check_license.py --directories tests/utils/kernel/linear_cross_entropy`: exit 0, no assertion.
  `check_device_api_usage.py --directory ./verl`: exit 0, no failure; the touched file is on the whitelist and is skipped.
- **Image unchanged for these waves:** the job's log reports `triton 3.5.0`, `triton_ascend 3.2.2` (log:364-365),
  `torch_npu 2.8.0.post2` (log:355), CANN toolkit 8.5.0.
- **Not repeated:** the pytest file (it needs torch), anything on NPU. No open PR or issue mentions `lce_asc` or
  `DriverConfig` (searched again tonight). No PR from the branch.
- **verl's own PR gate, run locally** (the work clone at `727af8a7`; the two scripts given the prepared title and the
  edited body through the environment variables and an event file they read): both accept. This time it is the gate
  itself, not the re-implementation of 2026-12-06.

**What is about to change under this branch.** #8955 puts the CANN 9.1.0 SGLang image on the `latest-sglang-a3-ubuntu`
tag. On Quay it has been there since 02:43 UTC on Dec 7; the mirror the nightly pulls from still served the 2026-09-28
image at 04:04 UTC. The new image has another stack (its Dockerfile builds sglang `v0.5.20` with
`torch-npu 2.10.0.post6`; which Triton it ends up with was not read). If the mirror follows before the next waves, this
defect may never be observed again. The fix would then be unneeded for that job, and would remain a guard against a
layout that `requirements-npu.txt` still pins. Decide after the first log on the new image.

## Second run of 2026-12-07: re-verification and correction

Written by the second scheduled run,
[47749069135](https://github.com/lxb007981/verl-ci-watch/actions/runs/47749069135). It pushed nothing and moved no
counter. Its part of the report is the last section of `reports/2026-12-07.md`.

- **Correction: the paragraph above is wrong where it expects this defect to leave the nightly image.** The first run
  did not read which Triton the CANN 9.1.0 image installs. The jobs API returns the log of a job that has finished
  inside a running workflow (`gh api repos/verl-project/verl/actions/jobs/<job id>/logs --allow-escape-sequences`). In
  the arm64 build of that image, job
  [146349014866](https://github.com/verl-project/verl/actions/runs/47733800573/job/146349014866) of run
  [47733800573](https://github.com/verl-project/verl/actions/runs/47733800573), on `de8f154d`:

  ```
  #11 [7/8] RUN ... git clone --recursive https://github.com/verl-project/verl.git verl && cd verl && pip install -r requirements-npu...
  #11 12.09 Collecting triton-ascend==3.2.2 (from -r requirements-npu.txt (line 23))
  #11 12.16   Downloading triton_ascend-3.2.2-cp312-cp312-manylinux_2_27_aarch64...whl (269.9 MB)
  #11 23.79 Collecting triton==3.5.0 (from triton-ascend==3.2.2->-r requirements-npu.txt (line 23))
  #12 [8/8] RUN pip list
  #12 0.428 triton                                   3.5.0
  #12 0.428 triton_ascend                            3.2.2
  ```

  This holds for every build of the image: `Dockerfile.ascend.sglang_9.1.0_a3:122` installs verl's own
  `requirements-npu.txt`, whose line 23 pins `triton-ascend==3.2.2`. The nightly runners are aarch64, so the arm64
  wheel is the one the job gets. On the new image the job still runs `triton 3.5.0` / `triton_ascend 3.2.2`, now on
  Python 3.12.13 and `torch_npu 2.10.0.post6`. With `ci-fix/sglang-npu-init-before-server-args` in, it should raise
  the same `AttributeError` at `lce_asc.py:115` there too. That is an expectation from the pin and the source, not a
  run. **The branch stays needed, and the PR is worth opening whatever image the job ends up on.**
- **The PR body was corrected.** Its two paragraphs that hedged on the new image now state the Triton versions read
  from the build log, and the alternative "move them to the CANN 9.1.0 image" is marked as not a way around the guard.
  The gate scripts were not re-run on the edited body; the edit is prose inside the Test section, far below the lines
  `check_pr_description.py` compares.
- **Re-verified from my own reads.**
  - The defect is still on `727af8a7`: `lce_asc.py:115` reads `_triton_driver._active`, blob `d0d12936…`.
  - The job failed earlier again, on the same frames as the first run describes: first scheduler traceback at log:2009-2036
    of `data/2026-12-07/logs/r47682981966_146188068081_quick_start_qwen3_0_6b_fsdp2_sglang_ascend.log`, driver error at
    log:2123-2171.
  - The fork head `024ed2ea` has `727af8a7` for its parent. Through the compare API its blobs equal those of the previous
    head `562baac9`: `1f11bb7d…` for `lce_asc.py` (11 added, 1 removed), `dddc9476…` for the test.
  - Run here, stdlib only: `py_compile` of both files, clean. `_ensure_ascend_triton_driver`, cut out with `ast` and run
    against four stand-in driver layouts (a script written tonight, not the branch's test): `main` raises
    `AttributeError: 'LegacyDriverConfig' object has no attribute '_active'` on the triton-ascend 3.2 layout and passes
    the other three; the branch passes all four.
- **Not repeated:** the pytest file, `ruff`, `mypy`, the hooks, the PR gate. The first run's results stand for the same
  commit. Nothing ran on an NPU.
- **Upstream, read again:** no PR exists from the branch. A search of open PRs for `lce_asc` or `DriverConfig` returns
  nothing.

## Re-verification of 2026-12-08

- **Not observed for a fifth night; the job fails earlier than before.**
  [146864555093](https://github.com/verl-project/verl/actions/runs/47886402831/job/146864555093) (2026-12-07 18:05 UTC,
  `main` `8fe1cc2a`, pod `10.0.1.188`, driver `26.1.3`) dies at `http_server_engine.py:62` on
  `ImportError: cannot import name 'admin_auth_headers'`, right after the ref and actor FSDP2 engines build (log:1919,
  1933) and before any rollout server is launched or step runs. Cause: #9078 moved verl
  to SGLang 1.0.0 APIs; the image has v0.5.20. No branch covers that; it is the entry
  `quick_start_qwen3_0_6b_fsdp2_sglang_ascend::importerror-cannot-import-name-admin-auth-headers-from-sglang-srt-utils-auth`
  in the memory.
- **The image is the one this record expected.** The job prints CANN toolkit 9.1.0 (log:45) and `pip list` reads
  `triton 3.5.0` / `triton_ascend 3.2.2` (log:367-368), `torch 2.10.0` / `torch_npu 2.10.0.post6` (log:356, 359),
  Python 3.12. So the guard is still wrong for the Triton pair this image carries, and `requirements-npu.txt` still
  pins `triton-ascend==3.2.2` on `main` `d8814ac5`.
- **The defect is still on `main`.** `lce_asc.py:115` reads `_triton_driver._active` outside its `try` (blob
  `e1337cb4…`). The file changed on `main` in #9106 (`6e66ef71`, 2026-12-08) everywhere but the guard: lines 113-134 are
  the same as on `727af8a7`. `git grep` on `origin/main`: this is the only code under `verl/` that reads Triton's driver
  selection.
- **The branch.** Fork head `c9fcbf66` has `d8814ac5` for its parent; `git range-diff` against `024ed2ea` reports `=`
  (identical patch). Blobs: `lce_asc.py` `2da3b8e3…` (it was `1f11bb7d…` on the previous two heads, because `main`'s
  file changed); the test file `dddc9476…`, unchanged.
- **Run here on `c9fcbf66`**, stdlib only, no torch or Triton:
  - `_ensure_ascend_triton_driver`, cut out with `ast` and run against five stand-in layouts (a script written tonight,
    not the branch's test): all five pass. The layouts are: upstream Triton with `_active=None` (selects Ascend);
    upstream Triton with `_active` set (no-op); triton-ascend 3.2, no `_active` and `active` bound (no-op, no
    `AttributeError`); no `_active` and `active` None (selects Ascend); `_triton_driver is None` (returns).
  - The same script on `main`'s file (a worktree at `d8814ac5`): the two layouts without `_active` raise
    `AttributeError: 'types.SimpleNamespace' object has no attribute '_active'`; the other three pass.
  - `ruff check` ("All checks passed!"), `ruff format --check` (2 files already formatted), `mypy` ("no issues found in 2
    source files"; weak evidence, `ignore_errors = true`), `py_compile` of both files: clean. `check_license`,
    `check_device_api_usage`, `check_import_boundaries` (323 files), `validate_structure`: exit 0. The PR gate on the
    edited body: both scripts accept.
  - **Not repeated:** the branch's pytest file (it needs torch), the full pre-commit suite, anything on NPU.
- **The vLLM jobs are not affected by this guard.** Their image installs `triton-ascend==3.6.0.post2` after
  `requirements-npu.txt` (`Dockerfile.ascend_9.2.1_a3:87`), and tonight's vLLM jobs print `triton 3.6.0` /
  `triton_ascend 3.6.0.post2`. Nine vLLM jobs ran tonight, six of them to their last step on the fused-kernel default.
- **Upstream, read again:** no PR exists from the branch (search API, `head:ci-fix/ascend-lce-triton-driver-config`: 0).
  Of the 51 open PRs matching `nightly_ci_ascend`, `special_npu`, `unquant`, `26032`, `nightly_ascend` or
  `ascend sglang`, none touches `lce_asc.py`.
