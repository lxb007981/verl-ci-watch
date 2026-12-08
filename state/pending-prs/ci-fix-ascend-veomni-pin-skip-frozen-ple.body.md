> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.
>
> **Smaller than it was on 2026-11-29.** The first commit of this branch, which
> aligned the VeOmni pin in the three Ascend workflows, is already on `main`:
> #8888 (`90b3f11f`) made the same one-line change. This branch now carries one
> commit only.

### What does this PR do?

Makes `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` fail when its trainer fails.

`tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh` pipes the trainer into `tee`
without `pipefail`, so the script exits with `tee`'s status. Between Nov 26 and Nov 29 the trainer
crashed at its first weight sync on every nightly, and GitHub recorded all four jobs as `success`:
[140121309974](https://github.com/verl-project/verl/actions/runs/45881384854/job/140121309974),
[140693461790](https://github.com/verl-project/verl/actions/runs/46054461946/job/140693461790),
[141085705709](https://github.com/verl-project/verl/actions/runs/46179528286/job/141085705709) and
[141459788260](https://github.com/verl-project/verl/actions/runs/46299139576/job/141459788260). Each one
finished in under 15 minutes without a training step. This job has no checking-script step, so nothing else
reports the crash.

The change is one line: `set -x` becomes `set -xo pipefail`.

**The crash itself is already fixed and is not what this PR is for.** Its cause was a VeOmni revision
mismatch left by #8825 (`export_weights() got an unexpected keyword argument 'skip_frozen_ple'`).
#8888 (`90b3f11f`, merged 2026-11-30 04:53 UTC) moved the three Ascend workflows from `9f533f46` to
`3336c403`, the revision `pyproject.toml` and `uv.lock` already carried. The first nightly on that commit
trained 15 of 15 steps: [142106710200](https://github.com/verl-project/verl/actions/runs/46491986693/job/142106710200).

**Why this is not a duplicate.** No open PR touches this script. On 2026-12-07 I read the file list of every open PR
that matches `pipefail`, `veomni`, `nightly_ci_ascend` or `special_npu` in GitHub's search: 73 PRs. None changes
`run_grpo_qwen3_30b_veomni_fsdp.sh`. Four change other scripts in the same directory (#8057, #8068, #9028, #9077).
Three of the `pipefail` hits are the HCCL-diagnostics drafts #8670, #8667 and #8732; they edit the nightly workflow
files, to wire in a diagnostics wrapper. No open PR mentions the script name. The name search was repeated on
2026-12-03, 2026-12-05 and 2026-12-07 with the same result. On 2026-12-08 the file lists of the 51 open PRs matching
`nightly_ci_ascend`, `special_npu`, `unquant`, `26032`, `nightly_ascend` or `ascend sglang` were read: none changes
this script.

**Please judge this against the contribution policy first.** verl's agent instructions ask contributors not to
open one-off PRs for tiny edits. As a standalone change this is a one-line PR. The case for it is that the
line hid a real regression for four nights on a job that has no other failure signal. The case against it is
its size. It may fit better folded into a substantive change to the nightly scripts. That is the reviewer's
call; the branch was kept so the option stays open.

### Checklist Before Starting

- [x] Search for similar PRs: https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+pipefail ,
  https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+run_grpo_qwen3_30b_veomni_fsdp ,
  https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+nightly_ascend
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)

### Test

**No NPU validation.** Nothing here was run on an NPU.

Commands run locally on 2026-12-01, on this branch as it stood then (`7a2804d4`, based on `main` `ad1bc168`),
without torch. The branch was rebased onto `main` `45251090` on 2026-12-03 (`9cc638fa`), onto `main`
`67507893` on 2026-12-04 (`a6bee370`), onto `main` `acaee214` on 2026-12-05 (`3913e674`) and onto `main`
`727af8a7` on 2026-12-07, where it is now commit `45d92c7c`. Each `git range-diff` reports the commit `=` (identical
patch), and the script file is byte-identical on all five bases. `bash -n` was repeated on each rebased commit and is
clean. The stub run below was repeated on 2026-12-05 on unmodified `main` (`acaee214`) and on `3913e674`, with the
same result. In that repeat `DEVICE=npu` was set in the environment, so the script's `npu` branch ran; the first run
took the `gpu` branch. On 2026-12-07 it was repeated once more in a shorter form: only the script's first line and its
trainer pipeline (lines 129-137), with `python3` replaced by a shell function that returns the chosen status. `main`
(`727af8a7`): trainer 1 -> script 0, trainer 0 -> 0. This branch (`45d92c7c`): 1 -> 1, 0 -> 0.

On 2026-12-08 the branch was rebased onto `main` `d8814ac5` as `7fd15231`, with an identical patch (`git range-diff`
`=`); the script was not touched on `main` in between (`set -x` on line 1, the `tee` pipe on line 137). `bash -n` is
clean. The stub run was repeated in the shorter form, with the script's own `set` line and its own pipeline line, the
trainer swapped for a stub that exits with a chosen status: `main` (`d8814ac5`) 1 -> 0 and 0 -> 0; this branch
(`7fd15231`) 1 -> 1 and 0 -> 0. The `tee`'d log is written in all four cases. The license, device-API and structure
hooks and verl's PR gate were run on `7fd15231` and accept.

- `bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh`: clean.
- The script, copied with only its `LOG_DIR` line redirected to a temp directory and `python3` replaced by a
  stub that exits with a chosen status (device detection answers "no torch_npu", so the `gpu` path runs):

  | script | trainer exits 1 | trainer exits 0 |
  |---|---|---|
  | unmodified `main` (`ad1bc168`) | 0 | 0 |
  | this branch (`7a2804d4`) | 1 | 0 |

  The `tee`'d log is written in all four cases. On `main` a trainer failure leaves the script at exit 0, which
  is the behaviour of the four green jobs above.

  Repeated on 2026-12-05, `npu` branch:

  | script | trainer exits 1 | trainer exits 0 |
  |---|---|---|
  | unmodified `main` (`acaee214`) | 0 | 0 |
  | this branch (`3913e674`) | 1 | 0 |

- `git range-diff` against the branch as pushed on 2026-11-30: the pin commit is gone ("patch contents already
  upstream") and this commit is reported `=` (identical patch).

What is **not** established:

- The exit status of a real successful trainer run is not printed anywhere in the job log. If the trainer
  exits non-zero after a good run for a harmless reason, this line would turn a healthy job red. The Nov 30
  log ends with the step 15 metrics and no traceback, which suggests a clean exit, but that is an inference.
- The full pre-commit suite was not run.

The job that should verify this is `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` (19:00 UTC wave). It should
stay green and reach `Training Progress: 100%|██████████| 15/15`, as it did on Nov 30
([142106710200](https://github.com/verl-project/verl/actions/runs/46491986693/job/142106710200)), on Dec 1
([142914741982](https://github.com/verl-project/verl/actions/runs/46723429204/job/142914741982), 15/15 in 23:56),
on Dec 3 ([144524074113](https://github.com/verl-project/verl/actions/runs/47182154587/job/144524074113), 15/15 in
21:46) and on Dec 4, on `main` `acaee214`
([145293238308](https://github.com/verl-project/verl/actions/runs/47405043029/job/145293238308), 15/15 in 17:25),
on Dec 5 ([145791717461](https://github.com/verl-project/verl/actions/runs/47557733303/job/145791717461), 15/15 in
22:35) and on Dec 6 ([146208529252](https://github.com/verl-project/verl/actions/runs/47689512231/job/146208529252),
15/15 in 22:26), and on Dec 7 on `main` `8fe1cc2a`
([146909092932](https://github.com/verl-project/verl/actions/runs/47898980596/job/146909092932), 15/15 in 18:02, no
traceback). I read the Dec 7 log by hand for that line, because `main`'s script reports a crashed trainer as `success`.

AI assistance: this branch was prepared by an automated agent (Claude) from nightly CI logs. No human has
reviewed or run it yet.

### API and Usage Example

No API or config change.

### Design & Code Changes

- `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh`: `set -x` becomes `set -xo pipefail`.
  `-e` and `-u` are not added; the script's `gpu` branch leaves `CKPT_DIR` unset.

Seen while tracing this, not addressed:

- Three other scripts run by this workflow also pipe into `tee` without `pipefail`:
  `run_ppo_qwen3-8b_fsdp_npu.sh`, `run_gspo_qwen3_30b_megatron_npu.sh` and
  `run_grpo_qwen3_30b_megatron_sglang_npu.sh`. Two of them are followed by a checking-script step, so a crash
  still fails the job: in [142028661596](https://github.com/verl-project/verl/actions/runs/46469912228/job/142028661596)
  (Nov 30 17:08 UTC) the training step is recorded as `success` although the trainer crashed, and only the
  check step fails. They were left alone to keep this change to the one job whose crash has no other signal.
  Whether their trainers exit 0 after a healthy run was not checked. It happened again on 2026-12-07 in
  [146824410532](https://github.com/verl-project/verl/actions/runs/47875060061/job/146824410532): all 16 workers of
  `run_grpo_qwen3_30b_megatron_sglang_npu.sh` died at import and the training step is `success`. A separate branch
  of 2026-12-08 fixes a different defect in that script (`ci-fix/ascend-sglang-unquant-sed-guard`); its missing
  `pipefail` is still unaddressed.
- Three sibling scripts already run under `set -xeuo pipefail` (`run_grpo_qwen3_5_2b_fsdp2_npu.sh`,
  `run_grpo_qwen3_5_2b_fsdp_turbo_npu.sh`, `run_gspo_qwen3_8b_fsdp2_npu.sh`), and their jobs pass with it.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to [the CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: ...
- [ ] Once your PR is ready for CI, send a message in [the `ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in [the `verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8g-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try the [Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.
