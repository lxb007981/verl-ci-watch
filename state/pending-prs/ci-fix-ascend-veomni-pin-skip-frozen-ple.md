# Pending fix branch — ci-fix/ascend-veomni-pin-skip-frozen-ple

- **Branch:** `ci-fix/ascend-veomni-pin-skip-frozen-ple` (two commits, `43b3c282` and `44f4e70d`, on `origin/main` `1b0ab73b`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-veomni-pin-skip-frozen-ple
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-veomni-pin-skip-frozen-ple
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-veomni-pin-skip-frozen-ple.body.md` (no PR opened)
- **PR title:** `[veomni, ci] fix: align the Ascend VeOmni pin with pyproject and fail the VeOmni nightly on a trainer crash`
- **Prepared:** 2026-11-29 (commits `8b1d680a` and `6e43a37e` on `22a8903a`); **rebased 2026-11-30** onto `1b0ab73b`
  (`43b3c282` and `44f4e70d`)

## Target job / run

- Job: `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` (19:00 UTC wave, image `verl:latest-vllm-a3-ubuntu`)
- Latest failing run: 46299139576, job 141459788260 (2026-11-29 19:08 UTC, `main` `22a8903a`, pod 10.0.2.106,
  driver 25.5.1) — https://github.com/verl-project/verl/actions/runs/46299139576/job/141459788260
- Earlier failing runs: 46179528286, job 141085705709 (2026-11-28 19:08 UTC, `22a8903a`, pod 10.0.2.174,
  driver 26.0.rc3) — https://github.com/verl-project/verl/actions/runs/46179528286/job/141085705709;
  46054461946, job 140693461790 (2026-11-27 19:08 UTC, `f4fb2b63`, pod 10.0.4.156,
  driver 26.0.rc3) — https://github.com/verl-project/verl/actions/runs/46054461946/job/140693461790;
  45881384854, job 140121309974 (2026-11-26 19:08 UTC, `8612d029`, pod 10.0.4.98,
  driver 25.5.1) — https://github.com/verl-project/verl/actions/runs/45881384854/job/140121309974
- Last passing run: 45682122300, job 139445095259 (2026-11-25 19:08 UTC, `main` `d577845e`, pod 10.0.3.235): 15/15 steps —
  https://github.com/verl-project/verl/actions/runs/45682122300/job/139445095259

Note: GitHub records the failing job as `success`, so it is absent from the failed-job list the watch collector
builds. Until the second commit lands, check this job's log directly each night: a healthy run logs
`Training Progress: 100%|██████████| 15/15` about 30 minutes after the trainer starts; the crash prints
`TypeError: export_weights() got an unexpected keyword argument 'skip_frozen_ple'` seconds after
`all initialize finished, ready to fit`. On the four failing nights the whole job took 8 to 14 minutes.

## Signature

`nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend::export-weights-unexpected-keyword-skip-frozen-ple`

## Root cause

`VERL_BUG`, a regression from #8825 (`64aef647`, merged 2026-11-26 11:18 UTC).

- #8825 replaced the VeOmni engine's in-verl weight export with VeOmni's `export_weights` and calls it as
  `export_weights(self.module, skip_frozen_ple=skip_frozen_ple)` (`verl/workers/engine/veomni/transformer_impl.py:711`).
  That keyword exists only in the VeOmni revision #8825 pinned in `pyproject.toml` and `uv.lock`:
  `3336c403bc86e68927bbc1259571402333e0facb` (VeOmni PR #1497).
- The three Ascend workflows that install VeOmni by URL were left at the previous revision
  `9f533f4613e8b3470fcc6b9b409c539e2391e6c1`, whose `export_weights(model)` takes one argument. The first
  weight sync therefore raises the TypeError above.
- The job does not fail because `run_grpo_qwen3_30b_veomni_fsdp.sh` pipes the trainer into `tee` without `pipefail`:
  the script exits with `tee`'s status, 0.

`64aef647` is the only commit on the VeOmni engine path in `d577845e..8612d029`. Since then no commit has touched the
VeOmni engine (`8612d029..1b0ab73b`); `22a8903a` (#8804) edited `nightly_ascend.yml` for the pip mirror only. On
`1b0ab73b` the three workflows still carry `9f533f46` while `pyproject.toml:572` and `uv.lock` carry `3336c403`
(re-checked 2026-11-30).

Fourth failing night, 2026-11-30 (waves of Nov 29): job 141459788260 on `22a8903a`, every step `success`, the job
19:08-19:16 UTC. It cloned VeOmni `9f533f46` (log lines 5067 and 5087), logged `all initialize finished, ready to fit` at
19:15:57 (log line 8594) and the same `TypeError` 2 s later (log lines 8669-8678, at the same verl lines:
`engine_workers.py:885` -> `transformer_impl.py:686` -> `:711`). No training step ran.

### Premises, read from the pinned sources with the GitHub API (not executed on NPU)

- VeOmni `9f533f46`, `veomni/models/checkpoint/convert.py:386`: `def export_weights(model: torch.nn.Module)`, no
  keyword-only parameter and no `**kwargs`. Parsing the signature with `ast` and binding the call
  `export_weights(model, skip_frozen_ple=True)` fails with the TypeError's text.
- VeOmni `3336c403`, same file, line 436: `def export_weights(model, *, skip_frozen_ple: bool = False)`. The call binds.
- The job installed `9f533f46`: its log shows the pip command and `Cloning ... (to revision 9f533f46...)`
  and `Successfully installed veomni-0.1.12`.
- Between the two revisions VeOmni advanced by 9 commits (187 files). Its `pyproject.toml` gained only an optional
  `hyper` extra, and the new `veomni/models/frozen_ple.py` imports `re` and `torch`, so the `--no-deps` install
  pulls in no new hard dependency.

## Fix

1. `43b3c282` (was `8b1d680a`) — `[veomni, ci] fix: align the VeOmni pin in Ascend workflows with pyproject`. One line
   each in `nightly_ascend.yml`, `e2e_ppo_trainer_veomni_vllm_ascend.yml`, `e2e_sft_llm_ascend.yml`: `9f533f46...` to
   `3336c403...`. Same change as #8835 made for the previous VeOmni bump.
2. `44f4e70d` (was `6e43a37e`) — `[ci] fix: propagate the trainer exit status in the VeOmni Ascend nightly script`.
   `set -x` to `set -xo pipefail` in `run_grpo_qwen3_30b_veomni_fsdp.sh`. Separate commit, so it can be dropped
   from the PR without touching the first.

## Validation

- 2026-11-29, on `6e43a37e`: the three workflows parse with `yaml.safe_load`; each carries exactly one VeOmni revision,
  equal to `pyproject.toml:572` and `uv.lock`. No occurrence of `9f533f46` remains in the repo.
  `bash -n` on the script. The script was then run against a stub `python3` (no torch, no NPU; only its `LOG_DIR`
  line redirected to a temp directory): on unmodified `main` `22a8903a` the script exits 0 when the trainer exits 1;
  on this branch it exits 1; both exit 0 when the trainer exits 0; the `tee`'d log is written either way.
- 2026-11-30: `origin/main` moved to `1b0ab73b` (one commit, an example launch script:
  `examples/ascend_extras/grpo_trainer/run_qwen3_5_122b_a10b_32k_megatron.sh`). Both commits were rebased, `git range-diff`
  reports `=` for each, and the branch was pushed with `--force-with-lease`. Repeated on the rebased branch, text checks
  only: `git grep 9f533f46` finds nothing; the three workflows, `pyproject.toml` and `uv.lock` carry `3336c403` only;
  `bash -n` is clean. The YAML parse and the stub-trainer run were **not** repeated.
- **Not run:** VeOmni `3336c403` itself, the full pre-commit suite, and anything on NPU. #8825 reports GPU validation
  only, so the nightly job is the first run of that revision on the Ascend image. Anything after the first weight sync
  is unverified. With the second commit, a failure there fails the job instead of passing silently.

## Related upstream

- #8825 — the regression (merged). Its companion is VeOmni PR #1497.
- #8835 — the precedent: the same alignment of the three Ascend workflows after #8817 bumped `pyproject.toml`.
- #8858 (open, head `6781e7fd`, "VeOmni CI pin" in its title) edits the GPU VeOmni workflows only; it does not touch
  the Ascend pins. Not a duplicate. Checked 2026-11-30: no open PR mentions `3336c403` or `skip_frozen_ple`.
- No PR exists from this branch (checked 2026-11-30 with
  `gh pr list --head lxb007981:ci-fix/ascend-veomni-pin-skip-frozen-ple --state all`).

## Follow-ups for the human (not addressed)

- Five other scripts in `tests/special_npu/nightly_ci_ascend/` also end in `| tee` without `pipefail`. Their crash is
  currently surfaced only by the checking-script step that follows: in job 141424247460 (2026-11-29 17:07 UTC) the training
  step is recorded as `success` although the trainer crashed, and only the check step fails.
- A green `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` is not evidence that training ran, until commit 2 lands.
