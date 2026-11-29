# Pending fix branch — ci-fix/ascend-veomni-pin-skip-frozen-ple

- **Branch:** `ci-fix/ascend-veomni-pin-skip-frozen-ple` (two commits, `8b1d680a` and `6e43a37e`, on `origin/main` `22a8903a`)
- **Fork branch URL:** https://github.com/lxb007981/verl/tree/ci-fix/ascend-veomni-pin-skip-frozen-ple
- **Compare link:** https://github.com/verl-project/verl/compare/main...lxb007981:ci-fix/ascend-veomni-pin-skip-frozen-ple
- **PR body to reuse:** `state/pending-prs/ci-fix-ascend-veomni-pin-skip-frozen-ple.body.md` (no PR opened)
- **PR title:** `[veomni, ci] fix: align the Ascend VeOmni pin with pyproject and fail the VeOmni nightly on a trainer crash`
- **Prepared:** 2026-11-29

## Target job / run

- Job: `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` (19:00 UTC wave, image `verl:latest-vllm-a3-ubuntu`)
- Latest failing run: 46179528286, job 141085705709 (2026-11-28 19:08 UTC, `main` `22a8903a`, pod 10.0.2.174,
  driver 26.0.rc3) — https://github.com/verl-project/verl/actions/runs/46179528286/job/141085705709
- The night before: 46054461946, job 140693461790 (2026-11-27 19:08 UTC, `main` `f4fb2b63`, pod 10.0.4.156,
  driver 26.0.rc3) — https://github.com/verl-project/verl/actions/runs/46054461946/job/140693461790
- First failing run: 45881384854, job 140121309974 (2026-11-26 19:08 UTC, `main` `8612d029`, pod 10.0.4.98,
  driver 25.5.1) — https://github.com/verl-project/verl/actions/runs/45881384854/job/140121309974
- Last passing run: 45682122300, job 139445095259 (2026-11-25 19:08 UTC, `main` `d577845e`, pod 10.0.3.235): 15/15 steps —
  https://github.com/verl-project/verl/actions/runs/45682122300/job/139445095259

Note: GitHub records the failing job as `success`, so it is absent from the failed-job list the watch collector
builds. Until the second commit lands, check this job's log directly each night: a healthy run logs
`Training Progress: 100%|██████████| 15/15` about 30 minutes after the trainer starts; the crash prints
`TypeError: export_weights() got an unexpected keyword argument 'skip_frozen_ple'` seconds after
`all initialize finished, ready to fit`.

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

`64aef647` is the only commit on the VeOmni engine path in `d577845e..8612d029`.

### Premises, read from the pinned sources with the GitHub API (not executed on NPU)

- VeOmni `9f533f46`, `veomni/models/checkpoint/convert.py:386`: `def export_weights(model: torch.nn.Module)`, no
  keyword-only parameter and no `**kwargs`. Parsing the signature with `ast` and binding the call
  `export_weights(model, skip_frozen_ple=True)` fails with the TypeError's text.
- VeOmni `3336c403`, same file, line 436: `def export_weights(model, *, skip_frozen_ple: bool = False)`. The call binds.
- The job installed `9f533f46`: its log shows the pip command and `Cloning ... (to revision 9f533f46...)`
  (log lines 302 and 5066-5068) and `Successfully installed veomni-0.1.12` (line 5086).
- Between the two revisions VeOmni advanced by 9 commits (187 files). Its `pyproject.toml` gained only an optional
  `hyper` extra, and the new `veomni/models/frozen_ple.py` imports `re` and `torch`, so the `--no-deps` install
  pulls in no new hard dependency.

## Fix

1. `8b1d680a` — `[veomni, ci] fix: align the VeOmni pin in Ascend workflows with pyproject`. One line each in
   `nightly_ascend.yml`, `e2e_ppo_trainer_veomni_vllm_ascend.yml`, `e2e_sft_llm_ascend.yml`: `9f533f46...` to
   `3336c403...`. Same change as #8835 made for the previous VeOmni bump.
2. `6e43a37e` — `[ci] fix: propagate the trainer exit status in the VeOmni Ascend nightly script`.
   `set -x` to `set -xo pipefail` in `run_grpo_qwen3_30b_veomni_fsdp.sh`. Separate commit, so it can be dropped
   from the PR without touching the first.

## Validation

- The three workflows parse with `yaml.safe_load`; each carries exactly one VeOmni revision, equal to
  `pyproject.toml:572` and `uv.lock`. No occurrence of `9f533f46` remains in the repo.
- `bash -n` on the script. The script was then run against a stub `python3` (no torch, no NPU; only its `LOG_DIR`
  line redirected to a temp directory): on unmodified `main` `22a8903a` the script exits 0 when the trainer exits 1;
  on this branch it exits 1; both exit 0 when the trainer exits 0; the `tee`'d log is written either way.
- **Not run:** VeOmni `3336c403` itself, the full pre-commit suite, and anything on NPU. #8825 reports GPU validation
  only, so the nightly job is the first run of that revision on the Ascend image. Anything after the first weight sync
  is unverified. With the second commit, a failure there fails the job instead of passing silently.

## Related upstream

- #8825 — the regression (merged). Its companion is VeOmni PR #1497.
- #8835 — the precedent: the same alignment of the three Ascend workflows after #8817 bumped `pyproject.toml`.
- #8858 (open, head `6781e7fd`, "VeOmni CI pin" in its title) edits the GPU VeOmni workflows only; it does not touch
  the Ascend pins. Not a duplicate.
- No open PR or issue mentions `3336c403` or the error text. No PR exists from this branch.

## Follow-ups for the human (not addressed)

- Five other scripts in `tests/special_npu/nightly_ci_ascend/` also end in `| tee` without `pipefail`. Their crash is
  currently surfaced only by the checking-script step that follows: in job 141052044463 (2026-11-28) the training step
  is recorded as `success` although the trainer crashed, and only the check step fails.
- A green `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` is not evidence that training ran, until commit 2 lands.
