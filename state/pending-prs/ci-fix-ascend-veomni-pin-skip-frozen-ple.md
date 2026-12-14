# Pending fix branch — ci-fix/ascend-veomni-pin-skip-frozen-ple

> **STATUS 2026-12-14: MERGED upstream as [#9169](https://github.com/verl-project/verl/pull/9169) (`4bf88526`, merged 2026-12-14 08:42 UTC). Safe for human deletion.**
> - `#9169` applied the exact remaining `set -xo pipefail` change to `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh` after the 2026-12-13 waves (`9cd40aac`).
> - Tonight's VeOmni run ([151198654692](https://github.com/verl-project/verl/actions/runs/49151327092/job/151198654692)) was hand-checked one final time and trained 15/15 steps cleanly in 17:52 (`Final validation metrics: None`, no traceback, pod `10.0.4.185`, driver `26.1.3`). Once future waves run on `4bf88526+`, manual log checks for silent crashes are no longer required.
> - Branch remains untouched on the fork at `770ed326` (not rebased or pushed).

> **STATUS 2026-12-10: rebased and force-pushed with lease; the job is green, and the script on `main` still lacks `pipefail`.**
> - Commit `770ed326` on `main` `8ab98b9b` (was `7fd15231` on `d8814ac5`), identical patch (`git range-diff` `=`). The
>   script was not touched on `main` in between. No PR was opened.
> - Not rebased on 2026-12-09 (that run hit its time budget).
> - The job concluded `success` on the 2026-12-09 19:08 UTC wave:
>   [148583636852](https://github.com/verl-project/verl/actions/runs/48382389017/job/148583636852). That is GitHub's
>   conclusion only; its log was not collected tonight and was not read.
> - Re-run tonight on `770ed326`, a runner without torch or pytest: `bash -n` on the script, clean. The stub-trainer
>   exit-status table was **not** repeated; the 2026-12-08 result stands for `7fd15231`, and the patch is identical.

> **STATUS 2026-12-08: rebased and force-pushed with lease; the job is healthy for the seventh night, and the script on `main` still lacks `pipefail`.**
> - Commit `7fd15231` on `main` `d8814ac5` (was `45d92c7c` on `727af8a7`), identical patch (`git range-diff` `=`). The
>   script was not touched on `main` in between. No PR was opened.
> - The job trained 15/15 on the 2026-12-07 waves, read by hand from the log:
>   [146909092932](https://github.com/verl-project/verl/actions/runs/47898980596/job/146909092932), 18:02 of training,
>   no traceback.
> - The exit-status check was repeated on `7fd15231`: `main` turns a trainer exit of 1 into a script exit of 0, the
>   branch into 1. The same gap hid a crash in the 30B Megatron+SGLang job tonight, whose training step is `success`
>   although all 16 workers died; that script now has its own branch for a different defect.
>   Details under "Re-verification of 2026-12-08" at the end of this record.

> **STATUS 2026-12-07: rebased and force-pushed with lease; the job is healthy for the sixth night, and the script on `main` still lacks `pipefail`.**
> - Commit `45d92c7c` on `main` `727af8a7` (was `3913e674` on `acaee214`), identical patch (`git range-diff` `=`). The two
>   commits that landed in between (#8955, #9029) do not touch the script. No PR was opened.
> - The job trained 15/15 on the 2026-12-06 waves:
>   [146208529252](https://github.com/verl-project/verl/actions/runs/47689512231/job/146208529252).
> - The stub-trainer table was repeated tonight: `main` turns a trainer exit of 1 into a script exit of 0, the branch into
>   1. The open-PR check was done on file lists this time: none of the 73 open PRs that match `pipefail`, `veomni`,
>   `nightly_ci_ascend` or `special_npu` touches the script.
>   Details under "Re-verification of 2026-12-07" at the end of this record.

> **STATUS 2026-12-06: unchanged; the job is healthy for the fifth night, and the script on `main` still lacks `pipefail`.**
> - `origin/main` did not move since 2026-12-05, so the commit stays `3913e674` on `acaee214` (its parent; ahead 1,
>   behind 0). Nothing was pushed, and no PR was opened.
> - The job trained 15/15 on the 2026-12-05 waves:
>   [145791717461](https://github.com/verl-project/verl/actions/runs/47557733303/job/145791717461).
> - The stub-trainer table was repeated tonight: `main` turns a trainer exit of 1 into a script exit of 0, the branch
>   into 1. Details under "Re-verification of 2026-12-06" at the end of this record.

> **STATUS 2026-12-01: the regression is fixed on `main`; one one-line commit is left on this branch.**
> - The VeOmni pin mismatch that crashed the job on Nov 26-29 was fixed upstream by #8888 (`90b3f11f`,
>   merged 2026-11-30 04:53 UTC), which changed the same three pin lines. The job then trained 15/15:
>   [142106710200](https://github.com/verl-project/verl/actions/runs/46491986693/job/142106710200).
> - On rebase the pin commit `43b3c282` was dropped ("patch contents already upstream").
> - What remains is the `pipefail` commit alone (`3913e674` after the 2026-12-05 rebase). **Before opening a PR for it, weigh verl's
>   contribution policy** (its `CLAUDE.md`: no one-off PRs for tiny edits). As a standalone PR this is a
>   one-line change. Keep it, fold it into a broader change to the nightly scripts, or drop it — the
>   reviewer's call. The same gap is why this job could pass green for four nights while crashing.

- **Branch:** `ci-fix/ascend-veomni-pin-skip-frozen-ple` (one commit, `770ed326`, on `origin/main` `8ab98b9b`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-veomni-pin-skip-frozen-ple
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-veomni-pin-skip-frozen-ple
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-veomni-pin-skip-frozen-ple.body.md` (no PR opened; rewritten on 2026-12-01, rebases noted 2026-12-03, 2026-12-04 and 2026-12-05)
- **Rebased 2026-12-05** onto `acaee214` and pushed with `--force-with-lease`: `a6bee370` -> `3913e674`, identical
  patch (`git range-diff` `=`). Ten commits landed on `main` in between; none touches the script, whose blob is
  `77376417…` on `45251090`, `67507893` and `acaee214` alike. On `acaee214` it still has `set -x` on line 1 and the
  `tee` pipe on line 137. The stub-trainer table was repeated on both revisions tonight and gives the same result:
  trainer exit 1 -> script exit 0 on `main`, 1 -> 1 on this branch; `bash -n` clean on `3913e674`. The job trained 15/15
  again on Dec 4 (job 145293238308, run 47405043029, pod `10.0.0.142`, driver `26.0.rc3`, VeOmni `3336c403`, 17:25 of
  training, 28 minutes end to end, no traceback). No PR exists from the branch; no open PR mentions the script or
  `pipefail veomni` (both searched 2026-12-05).
- **Rebased 2026-12-04** onto `67507893` and pushed with `--force-with-lease`: `9cc638fa` -> `a6bee370`, identical
  patch (`git range-diff` `=`). #8978 landed in between; it did not touch the script (`git diff` empty between
  `45251090` and `67507893`), so the stub-trainer result of 2026-12-01 carries over and was not repeated. `bash -n`
  repeated on `a6bee370`: clean. On `67507893` the script still has `set -x` on line 1 and the `tee` pipe on line
  137. The job trained 15/15 again on Dec 3 (job 144524074113, run 47182154587, pod 10.0.0.147, driver 25.5.1,
  VeOmni `3336c403`, 21:46 of training, 37 minutes end to end, no traceback). No PR exists from the branch; no open
  PR mentions the script (both searched 2026-12-04).
- **Rebased 2026-12-08** onto `d8814ac5` and pushed with `--force-with-lease`: `45d92c7c` -> `7fd15231`, identical
  patch (`git range-diff` `=`). Ten commits landed on `main` in between (#9077 to #9110); none touches the script,
  whose blob is `77376417…` on `main` and `f8deaed4…` on every head of this branch. On `d8814ac5` it still has `set -x`
  on line 1 and the `tee` pipe on line 137. `bash -n` clean on `7fd15231`; the exit-status check gives the same result
  (see the last section). The job trained 15/15 on Dec 7 (job 146909092932, run 47898980596, pod `10.0.11.31`, driver
  `26.0.rc3`, VeOmni `3336c403`, 18:02 of training, no traceback). No PR exists from the branch.
- **Rebased 2026-12-10** onto `8ab98b9b` and pushed with `--force-with-lease`: `7fd15231` -> `770ed326`, identical
  patch (`git range-diff` `=`). The script was not touched on `main` in between. `bash -n` clean on `770ed326`. The
  exit-status check and the open-PR search were not repeated. The job concluded `success` on Dec 9 (job
  148583636852, run 48382389017); its log was not read. No PR exists from the branch.
- **PR title:** `[ci] fix: propagate the trainer exit status in the VeOmni Ascend nightly script`
  (the earlier title named the pin alignment too; that part is upstream)
- **Prepared:** 2026-11-29 (commits `8b1d680a` and `6e43a37e` on `22a8903a`); **rebased 2026-11-30** onto `1b0ab73b`
  (`43b3c282` and `44f4e70d`); **rebased 2026-12-01** onto `ad1bc168` (`43b3c282` dropped, `44f4e70d` -> `7a2804d4`)
- **Checked 2026-12-02: no change, nothing pushed.** `origin/main` is still `ad1bc168`, so there was nothing to rebase; the
  fork head is `7a2804d4` (`ls-remote`). Re-read tonight: the branch's diff against `origin/main` is the single `pipefail`
  line; on `main` the script still has `set -x` at line 1 and the `tee` pipe at line 137; no PR exists from the branch; no
  open PR updated since 2026-11-30 mentions the script. No nightly ran between the two reports (the run labelled
  2026-12-02 fired at 16:28 UTC on 2026-12-01, before the first Dec 1 wave), so "last night" above still means the night of
  2026-11-30 → 2026-12-01 and the job was not re-checked.
- **Rebased 2026-12-03** onto `45251090` and pushed with `--force-with-lease`: `7a2804d4` -> `9cc638fa`, identical
  patch (`git range-diff` `=`). The script file is byte-identical between `ad1bc168` and `45251090` (`git diff`
  empty), so the stub-trainer result of 2026-12-01 carries over and was not repeated; `bash -n` was repeated on
  `9cc638fa` and is clean. On `45251090` the script still has `set -x` on line 1 and the `tee` pipe on line 137.
  The job trained 15/15 again on Dec 1 (job 142914741982, run 46723429204, pod 10.0.2.112, driver 25.5.1,
  `ad1bc168`, VeOmni `3336c403`, 39 minutes). No PR exists from the branch; no open PR mentions the script or
  `nightly_ascend` (both searches repeated tonight).

## Target job / run

- Job: `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` (19:00 UTC wave, image `verl:latest-vllm-a3-ubuntu`)
- **Last night passed: 15/15 steps**, job 142106710200, run 46491986693 (2026-11-30 19:09 UTC, `main` `d831e7e4`,
  pod 10.0.2.167, driver 26.0.rc3, VeOmni `3336c403`) — https://github.com/verl-project/verl/actions/runs/46491986693/job/142106710200
- Failing nights, all `success` on GitHub: 46299139576, job 141459788260 (2026-11-29 19:08 UTC, `22a8903a`, pod
  10.0.2.106, driver 25.5.1) — https://github.com/verl-project/verl/actions/runs/46299139576/job/141459788260;
  46179528286, job 141085705709 (2026-11-28 19:08 UTC, `22a8903a`, pod 10.0.2.174, driver 26.0.rc3) —
  https://github.com/verl-project/verl/actions/runs/46179528286/job/141085705709; 46054461946, job 140693461790
  (2026-11-27 19:08 UTC, `f4fb2b63`, pod 10.0.4.156, driver 26.0.rc3) —
  https://github.com/verl-project/verl/actions/runs/46054461946/job/140693461790; 45881384854, job 140121309974
  (2026-11-26 19:08 UTC, `8612d029`, pod 10.0.4.98, driver 25.5.1) —
  https://github.com/verl-project/verl/actions/runs/45881384854/job/140121309974
- Earlier passing run: 45682122300, job 139445095259 (2026-11-25 19:08 UTC, `main` `d577845e`, pod 10.0.3.235): 15/15 steps —
  https://github.com/verl-project/verl/actions/runs/45682122300/job/139445095259

Note: until the remaining commit lands, a green VeOmni job is not evidence that training ran. A healthy run takes
about 40 minutes end to end and logs `Training Progress: 100%|██████████| 15/15`; the crash used to come 8 to 14
minutes in, seconds after `all initialize finished, ready to fit`.

## Signature

`nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend::export-weights-unexpected-keyword-skip-frozen-ple`

## Root cause

`VERL_BUG`, a regression from #8825 (`64aef647`, merged 2026-11-26 11:18 UTC). Fixed on `main` since
2026-11-30 04:53 UTC by #8888 (`90b3f11f`).

- #8825 replaced the VeOmni engine's in-verl weight export with VeOmni's `export_weights` and calls it as
  `export_weights(self.module, skip_frozen_ple=skip_frozen_ple)` (`verl/workers/engine/veomni/transformer_impl.py:711`).
  That keyword exists only in the VeOmni revision #8825 pinned in `pyproject.toml` and `uv.lock`:
  `3336c403bc86e68927bbc1259571402333e0facb` (VeOmni PR #1497).
- The three Ascend workflows that install VeOmni by URL were left at the previous revision
  `9f533f4613e8b3470fcc6b9b409c539e2391e6c1`, whose `export_weights(model)` takes one argument. The first
  weight sync therefore raised `TypeError: export_weights() got an unexpected keyword argument 'skip_frozen_ple'`.
- #8888, "[perf, hardware, training_utils] feat: optimize CUDA/Ascend fused linear cross entropy with Triton and
  TileLang", changed exactly those three lines to `3336c403` (read from its diff on 2026-12-01): the same change
  as this branch's first commit.
- The job did not fail because `run_grpo_qwen3_30b_veomni_fsdp.sh` pipes the trainer into `tee` without `pipefail`:
  the script exits with `tee`'s status, 0. **This part is still open on `main`** (line 1 is `set -x`).

Evidence of the pass on 2026-11-30 (`data/2026-12-01/logs/r46491986693_142106710200_…veomni-fsdp_ascend.log`):
`Cloning … (to revision 3336c403…)` at line 5067, `Successfully installed veomni-0.1.12` at line 5086,
`all initialize finished, ready to fit` at 19:22:20 UTC (line 11471), first training step at 19:24:50 (line 11694),
`Training Progress: 100%|██████████| 15/15 [24:20<00:00, 97.40s/it]` at 19:49:11 (lines 11829-11830). No traceback
in the log; it ends with the step 15 metrics.

### Premises, read from the pinned sources with the GitHub API on 2026-11-29 (not executed on NPU)

- VeOmni `9f533f46`, `veomni/models/checkpoint/convert.py:386`: `def export_weights(model: torch.nn.Module)`, no
  keyword-only parameter and no `**kwargs`.
- VeOmni `3336c403`, same file, line 436: `def export_weights(model, *, skip_frozen_ple: bool = False)`.

## Fix

1. ~~Align the VeOmni pin in the three Ascend workflows with `pyproject.toml`~~ — **upstream via #8888**; dropped
   from this branch on rebase.
2. `45d92c7c` (`3913e674` before the 2026-12-07 rebase, `a6bee370` before 2026-12-05, `9cc638fa` before
   2026-12-04, `7a2804d4` before 2026-12-03) — `[ci] fix: propagate the trainer exit status in the
   VeOmni Ascend nightly script`. `set -x` to
   `set -xo pipefail` in `run_grpo_qwen3_30b_veomni_fsdp.sh`. One line.

## Validation

- 2026-12-01, on the rebased commit `7a2804d4` (`main` `ad1bc168`), without NPU or torch:
  - `git range-diff 1b0ab73b..44f4e70d origin/main..HEAD`: commit 1 is gone, commit 2 is `=` (identical patch).
  - `bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh`: clean.
  - Stub-trainer run, repeated on the new base (`work/scratch/veomni_stub_exit_status.sh`): the script copied with
    only its `LOG_DIR` line redirected, `python3` replaced by a stub. `main` `ad1bc168`: trainer exit 1 -> script
    exit 0, trainer exit 0 -> 0. This branch: 1 -> 1, 0 -> 0. The `tee`'d log is written in all four cases.
  - The script itself is identical on `1b0ab73b` and `ad1bc168` (`git diff` empty), so the Nov 29 result carries
    the same meaning on the new base.
  - Duplicate-work checks for the remaining change: no open PR touches the script; the `pipefail` hits are the
    HCCL-diagnostics drafts #8670, #8667, #8732 (file lists read; none includes it).
- **Not established:** the exit status of a real successful trainer run is not printed in the job log. If the
  trainer exits non-zero after a good run for a harmless reason, the line turns a healthy job red. The Nov 30 log
  ends cleanly, which suggests, not proves, a clean exit.
- **Not run:** the full pre-commit suite, and anything on NPU.
- Earlier (2026-11-29, on `6e43a37e`): the three workflows parsed with `yaml.safe_load` and matched
  `pyproject.toml:572` and `uv.lock` — now moot, that change is upstream.

## Related upstream

- #8825 — the regression (merged). Its companion is VeOmni PR #1497.
- #8888 — carried the pin fix to `main` (merged 2026-11-30 04:53 UTC).
- #8835 — the precedent: the same alignment of the three Ascend workflows after #8817 bumped `pyproject.toml`.
- No PR exists from this branch (checked 2026-12-01 and 2026-12-03 with
  `gh pr list --head lxb007981:ci-fix/ascend-veomni-pin-skip-frozen-ple --state all`).

## Follow-ups for the human (not addressed)

- Three other scripts run by `nightly_ascend.yml` pipe into `tee` without `pipefail`: `run_ppo_qwen3-8b_fsdp_npu.sh`,
  `run_gspo_qwen3_30b_megatron_npu.sh`, `run_grpo_qwen3_30b_megatron_sglang_npu.sh`. Two are followed by a
  checking-script step, so a crash still fails the job, but the training step itself is recorded `success`
  (job 142028661596 on 2026-11-30 17:08 UTC). Three sibling scripts already run under `set -xeuo pipefail`.
- A green `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` is still not evidence that training ran, until the
  remaining commit lands. Check that the job takes about 40 minutes and logs `Training Progress: 100%|██████████| 15/15`.

## Second run of 2026-12-05: re-verification

A second scheduled run analysed the same night, after the first one had committed. It pushed nothing: the fork head is
still `3913e674`.

- **Same patch.** The old commit `a6bee370` cannot be fetched by hash from the fork; through the commits API the
  script's blob is `f8deaed4…` there and on the rebased commit.
- **Exit status, checked with the script's own text** (`work/scratch/check_veomni_pipefail.py`): its first line and its
  final pipeline, with the trainer swapped for a stub that exits 0 or 1 and the setup in between left out. `main`
  (`set -x`): 1 -> 0, 0 -> 0. The branch (`set -xo pipefail`): 1 -> 1, 0 -> 0. The tee'd log is written in all four
  cases. `bash -n`: clean.
- **The job, checked by hand again:** `Training Progress: 100%|██████████| 15/15 [17:25<00:00, 67.02s/it]`, no traceback,
  29 minutes end to end ([145293238308](https://github.com/verl-project/verl/actions/runs/47405043029/job/145293238308)).
  So the "about 40 minutes" in the follow-up above is an upper figure: tonight a healthy run took 29.

## Re-verification of 2026-12-06

`origin/main` is still `acaee214`, and the fork head is still `3913e674`, whose parent is `acaee214` (ahead 1, behind
0). Nothing was pushed and no PR was opened. This section covers the 2026-12-05 waves; the report is
`reports/2026-12-06.md`.

- **The job, checked by hand: healthy for the fifth night.** `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend`,
  [145791717461](https://github.com/verl-project/verl/actions/runs/47557733303/job/145791717461), run
  [47557733303](https://github.com/verl-project/verl/actions/runs/47557733303) (2026-12-05 19:07 UTC wave, pod
  `10.0.2.100`, driver `25.5.1`, VeOmni `3336c403`, extra log:5061-5067): `Training Progress:
  100%|██████████| 15/15 [22:35<00:00, 85.15s/it]` (extra log:12624), 19:07:53 to 19:48:09 UTC, 40 minutes end to end, no
  traceback in the log.
- **The script on `main` is unchanged.** Its blob on `acaee214` is `77376417…`, the one recorded for `45251090` and
  `67507893`: `set -x` on line 1, the `tee` pipe on line 137, no `pipefail`.
- **Exit status, checked again** (`work/scratch/stubtrainer.py`, written afresh tonight): each script's own first line
  and own final pipeline, the trainer swapped for a stub that exits 0 or 1, the log directory pointed into the scratch
  area. `main` (`set -x`): 1 -> 0, 0 -> 0. The branch (`set -xo pipefail`): 1 -> 1, 0 -> 0. The tee'd log is written in
  all four cases. `bash -n` on the branch's script: clean.
- **Not repeated:** the PR gate, anything on NPU. An open-PR search for `veomni` returns twelve PRs; none is from this
  branch, and #8858 (its title names a VeOmni CI pin) is still among them, last updated 2026-11-26. Whether any of them
  touches this script was not checked file by file tonight.
  (Settled on 2026-12-07, see the next section.)

## Re-verification of 2026-12-07

`origin/main` moved from `acaee214` to `727af8a7` after the waves (#8955 and #9029, both on Dec 7; nine files, all
workflows, Dockerfiles and one doc). The fork head was `3913e674` and is now `45d92c7c`, pushed with
`--force-with-lease`; `git range-diff` reports the commit `=`. Nothing else was pushed and no PR was opened. This section
covers the 2026-12-06 waves; the report is `reports/2026-12-07.md`.

- **The job, checked by hand: healthy for the sixth night.** `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend`,
  [146208529252](https://github.com/verl-project/verl/actions/runs/47689512231/job/146208529252), run
  [47689512231](https://github.com/verl-project/verl/actions/runs/47689512231) (2026-12-06 19:07 UTC wave, pod
  `10.0.0.196`, driver `25.5.1`, VeOmni `3336c403`, extra log:5061): `Training Progress:
  100%|██████████| 15/15 [22:26<00:00, 85.60s/it]` (extra log:12354), 19:08:23 to 19:47:29 UTC, 39 minutes end to end, no
  traceback and no `##[error]` in the log.
- **The script on `main` is unchanged.** Its blob on `727af8a7` is `77376417…`: `set -x` on line 1, the `tee` pipe on
  line 137, no `pipefail`. The branch's blob is `f8deaed4…`.
- **Exit status, checked again** (`work/scratch/stubtrainer.py`, written afresh tonight). Shorter than the earlier
  repeats: only each script's own first line and its own trainer pipeline (lines 129-137), with `python3` replaced by a
  shell function that returns 0 or 1 and the log directory pointed into the scratch area. `main`: 1 -> 0, 0 -> 0. The
  branch: 1 -> 1, 0 -> 0. The tee'd log is written in all four cases. `bash -n` on the branch's script: clean.
- **verl's own PR gate, run locally** (the work clone at `727af8a7`, the scripts given the prepared title and body
  through the environment variables and an event file they read): `check_pr_title.py` accepts `[ci] fix: ...`;
  `check_pr_description.py` accepts the body.
- **Duplicate-work checks, on file lists this time.** The open-PR searches for `pipefail` (30 PRs), `veomni` (39),
  `nightly_ci_ascend` (5) and `special_npu` (5) give 73 different PRs. One GraphQL query read the files of all 73
  (each list under the 100-file cap): none changes `run_grpo_qwen3_30b_veomni_fsdp.sh`. Four change other scripts in
  the same directory (#8057, #8068, #9028, #9077), and three of the `pipefail` hits edit nightly workflow files
  instead (#8667 `nightly_ascend_multinode.yml`; #8670 and #8732 `nightly_ascend.yml`), which is the HCCL diagnostics
  wrapper. No open PR mentions the script name. No PR exists from the branch. This settles the question the
  2026-12-06 section left open.
- **Not repeated:** anything on NPU.

## Second run of 2026-12-07: re-verification

Written by the second scheduled run,
[47749069135](https://github.com/lxb007981/verl-ci-watch/actions/runs/47749069135). It pushed nothing and moved no
counter. Its part of the report is the last section of `reports/2026-12-07.md`. Nothing here changes the record above.

- **The job, checked by hand: healthy.** I fetched
  [146208529252](https://github.com/verl-project/verl/actions/runs/47689512231/job/146208529252) myself:
  `Training Progress: 100%|██████████| 15/15 [22:26<00:00, 85.60s/it]` and `89.75s/it` on the next line, then `'Final
  validation metrics: None'`, no traceback. VeOmni is cloned at `3336c403` (three lines of the pip install say so).
- **The branch.** Fork head `45d92c7c` has `727af8a7` for its parent. Through the compare API its script blob equals that
  of the previous head `3913e674`: `f8deaed4…`, one line changed (`set -x` -> `set -xo pipefail`). On `727af8a7` the
  script is still blob `77376417…`.
- **Exit status, run here** (stdlib harness written tonight: each script's own first line and final `| tee` pipeline,
  the trainer a shell function that returns 0 or 1): `main` 1 -> 0 and 0 -> 0; the branch 1 -> 1 and 0 -> 0; the tee'd
  log is written in all four cases. `bash -n` on the branch's script: clean.
- **Upstream, read again:** no PR exists from the branch, and no open PR matches the script's name or has `pipefail`
  in its title.
- **Not repeated:** the PR gate, the pre-commit hooks, anything on NPU.

## Re-verification of 2026-12-08

- **The job, checked by hand: healthy, seventh night.** I fetched
  [146909092932](https://github.com/verl-project/verl/actions/runs/47898980596/job/146909092932) myself
  (`data/2026-12-08/logs/extra/`): `Training Progress: 100%|██████████| 15/15 [18:02<00:00, 67.31s/it]` and `72.15s/it`
  on the next line (extra log:12607-12608), no traceback. VeOmni is cloned at `3336c403` (extra log:5061). Pod
  `10.0.11.31`, driver `26.0.rc3`, `main` `8fe1cc2a`. The job ran on the 19:09 UTC wave and has no checking-script
  step (its step list ends with the run step), so this read is still the only evidence that the trainer did not crash.
- **The gap showed again tonight, in another job.** `nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend`,
  [146824410532](https://github.com/verl-project/verl/actions/runs/47875060061/job/146824410532): all 16 workers died
  at an import four minutes in, and GitHub records the training step as `success`. Its script has the same last line
  (`"$@" | tee $LOG_DIR/$SCRIPT_NAME.log`, line 243) under `set -x` (line 2). A new branch of today,
  `ci-fix/ascend-sglang-unquant-sed-guard`, fixes the import failure in that script and leaves `pipefail` out.
- **The branch.** Fork head `7fd15231` has `d8814ac5` for its parent; `git range-diff` against `45d92c7c` reports `=`.
  The script's blob is `f8deaed4…`; on `main` `d8814ac5` it is `77376417…`.
- **Exit status, run here** (stdlib harness: the script's own `set` line and its own final `| tee` pipeline, the trainer
  swapped for a stub that exits with a chosen status): `main` 1 -> 0 and 0 -> 0; the branch 1 -> 1 and 0 -> 0; the tee'd
  log is written in all four cases. The `main` side was run on `d8814ac5`. `bash -n` on the branch's script: clean.
  `check_license`, `check_device_api_usage` and `validate_structure` on `7fd15231`: exit 0. The PR gate on the edited
  body: both scripts accept.
- **Upstream, read again:** no PR exists from the branch (search API, `head:ci-fix/ascend-veomni-pin-skip-frozen-ple`:
  0). Of the 51 open PRs matching `nightly_ci_ascend`, `special_npu`, `unquant`, `26032`, `nightly_ascend` or
  `ascend sglang`, none changes this script.
- **Not repeated:** the full pre-commit suite, anything on NPU.
