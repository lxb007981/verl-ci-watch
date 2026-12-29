> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.

> [!IMPORTANT]
> **SUPERSEDED on 2026-12-30. Do not open a PR from this branch.**
> [verl-project/verl#9595](https://github.com/verl-project/verl/pull/9595) merged on 2026-12-29 (commit `24878524`). It deletes the
> same line from this script, and its result is the same file. On `main` the same night the job completed 15/15 steps: job
> [162738781731](https://github.com/verl-project/verl/actions/runs/52592922512/job/162738781731) in run
> [52592922512](https://github.com/verl-project/verl/actions/runs/52592922512). A PR from this branch would re-apply a change that
> `main` already has. The text below is kept as the analysis behind the change. It was last amended on 2026-12-29 and still
> describes #9595 as open and the job as not having trained on this image.

### What does this PR do?

Removes a stale version override from `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh`, so
that `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` can start its vLLM server on the vLLM 0.34.0 Ascend image
(#9436, `45a81b6e`).

The script's `npu` branch exports `VLLM_VERSION=0.30.0`. vLLM-Ascend reads that variable in place of
`vllm.__version__` (`vllm_ascend/utils.py`, `vllm_version_is`). On the new image the probe therefore answers "not
0.34.0", and `vllm_ascend/core/scheduler_output.py` takes its non-0.34.0 branch, which imports a name that vLLM
v0.34.0 does not have:

```
File "/vllm-ascend/vllm_ascend/core/scheduler_output.py", line 19, in <module>
    from vllm.v1.core.sched.output import IterationDetails
ImportError: cannot import name 'IterationDetails' from 'vllm.v1.core.sched.output' (/vllm/vllm/v1/core/sched/output.py)
```

Job [158868345925](https://github.com/verl-project/verl/actions/runs/51414909643/job/158868345925)
(run [51414909643](https://github.com/verl-project/verl/actions/runs/51414909643), 2026-12-23 19:07 UTC wave, `main`
`a0a9541f`, image `verl:latest-vllm-a3-ubuntu`: CANN 9.3.0-beta.2, `vllm 0.34.0+empty`, `vllm-ascend
0.34.0rc2.dev285+g045f9af07`, `torch-npu 2.13.0.post1+dev20261216`). The `vLLMHttpServer` actor fails in
`launch_server`, the driver raises `RayTaskError(ImportError)`, and the job exits 1 after 7 minutes, before any
training step (log lines 5454 and 11343-11423). The same crash recurred on every wave since, through 2026-12-28, with `main` still
exporting the variable (jobs and commits under Test).

**Cause.** The pin tracks the image's vLLM version by hand: #8525 moved it from 0.23.0 to 0.30.0 together with the
0.30.0 stack. #9436 moved the Ascend vLLM images to 0.34.0 and did not touch this script. The image that
`docker-build-ascend-a3.yml` published from #9446 (`fdef1127`, run
[51232569156](https://github.com/verl-project/verl/actions/runs/51232569156), finished 2026-12-23 04:46 UTC) is the
first one on the new stack, and the 2026-12-23 waves were the first nightly waves on it.

**Change.** Delete the export. The image's vLLM reports `0.34.0+empty`, and `vllm_version_is` strips the local
version segment itself, so the real version is found without help. The same code is in vLLM-Ascend v0.30.0, so the
override was already redundant on the previous image; on this one it is wrong. Nothing replaces it: a number that is
bumped by hand goes stale at the next upgrade.

**Why the sibling jobs did not fail.** No other Ascend nightly script sets the variable. The two vLLM jobs of the
same waves that ran to completion on the same image,
[nightlyCI_ppo-qwen3-8b-fsdp-vllm_ascend](https://github.com/verl-project/verl/actions/runs/51390100788/job/158782154695)
and [nightlyCI_gspo-qwen3-30b-megatron-vllm_ascend](https://github.com/verl-project/verl/actions/runs/51401961058/job/158823354329),
loaded the same vLLM-Ascend plugin code and trained 15/15 steps.

**This fixes the observed crash only.** The job has not run a training step on this image yet, and no other VeOmni
workflow has either: the last run of `e2e_ppo_trainer_veomni_vllm_ascend.yml` is from 2026-12-15.

**Duplicate-work checks. No longer clear: PR #9595 makes this change.** verl's contribution policy asks why a PR is not a duplicate.
The answer today is that this branch is one. The record below is what the searches found from 2026-12-24 to 2026-12-27, before #9595
was opened on 2026-12-28: no open issue or PR in verl-project/verl
mentions `IterationDetails`. The open PRs that mention `VLLM_VERSION` are #4470, #6212 and #8610 (LoRA weight update, Ulysses SP and
distillation by title; none removes the override; an earlier version of this text named only #4470). No open PR changes this script:
of the open PRs matching `nightly_ci_ascend`, four change
`.github/workflows/nightly_ascend.yml` (#9385, #8670, #8328, #8057) and none of their diffs mentions `VLLM_VERSION`;
none of the open PRs with `veomni` in the title changes a file under `tests/special_npu` or the nightly workflow.
Query links are in the checklist below.

**What #9595 is.** `[docker, ci] fix: update CANN images and repair Ascend training tests`, open, approved, waiting on the author's
CLA. It deletes the same `export` line, so the script ends as the same git blob (`f03e13749f3`) as on this branch. It also moves the
Ascend Dockerfiles to a newer CANN base image, so this job will run on a new image once it merges.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:pr is:open IterationDetails](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+IterationDetails),
  [is:issue is:open IterationDetails](https://github.com/verl-project/verl/issues?q=is%3Aissue+is%3Aopen+IterationDetails),
  [is:pr is:open VLLM_VERSION](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+VLLM_VERSION),
  [is:pr is:open nightly_ci_ascend](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+nightly_ci_ascend),
  [is:pr is:open veomni in:title](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+veomni+in%3Atitle).
  As of 2026-12-27, none changes this script or fixes this failure. On 2026-12-29 the `IterationDetails` query returns only #9595,
  which does both.
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[ci, veomni] fix: drop the stale VLLM_VERSION override from the Ascend nightly script`
  - No API change, so no `[BREAKING]`.

### Test

**No NPU validation.** Nothing here was run on an NPU or inside the vLLM 0.34.0 image. The evidence is the nightly
job's log and the vLLM and vLLM-Ascend sources read through the GitHub API.

Run on a CPU runner on 2026-12-24, on this branch as it was first pushed (commit `3189d21e`, one commit on `main` `a0598864`):

```bash
bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh   # clean
python3 tests/special_sanity/check_pr_title.py        # PR_TITLE set to the title above: valid
python3 tests/special_sanity/check_pr_description.py  # this body in a PR event file: accepted
git grep -n VLLM_VERSION                              # the script no longer appears
python3 tests/special_sanity/check_license.py --directories .   # exit 0 (it scans .py files only)
```

The branch was rebased on 2026-12-26 to commit `b05e3cac`, one commit on `main` `8fcf000b`. The job failed again that
night on the same import, with `main` still exporting the variable. Repeated on `b05e3cac`: `bash -n` clean, and
`git diff origin/main --stat` is one file with one deletion. The script and the nightly workflow did not change on `main` between
the two bases. The title and description checks above were repeated on 2026-12-26 with this title and body, and both accept. The
license check was not repeated.

Rebased again on 2026-12-27, onto `main` `8cbf2fe2`. The branch is now commit `a4411cb8`, and the script is byte-identical to
`b05e3cac`'s (same git blob). The job failed that night for the third recorded time, on the same import: job
[160760139192](https://github.com/verl-project/verl/actions/runs/51994506828/job/160760139192), run
[51994506828](https://github.com/verl-project/verl/actions/runs/51994506828), 2026-12-26 19:07 UTC wave, `main` `8cbf2fe2`, CANN
9.3.0.P036, `vllm 0.34.0+empty`, `vllm-ascend 0.34.0rc2.dev309+g47226b0b1`. It exited 1 after 5 min 54 s, before any training step.
`main` `8cbf2fe2` still exports the variable (line 28 of the script). Repeated on `a4411cb8`: `bash -n` clean, and the two PR
gates accept this title and this body.

**Re-checked on 2026-12-29. The job failed twice more with the same error.** No report covered the 2026-12-27 waves, so that
night's log was read tonight: job [161281424481](https://github.com/verl-project/verl/actions/runs/52157172114/job/161281424481), run
[52157172114](https://github.com/verl-project/verl/actions/runs/52157172114), `main` `8cbf2fe2`. And it failed on 2026-12-28: job
[161966670456](https://github.com/verl-project/verl/actions/runs/52365110815/job/161966670456), run
[52365110815](https://github.com/verl-project/verl/actions/runs/52365110815), `main` `5b337616`, CANN 9.3.0.P036, `vllm 0.34.0+empty`,
`vllm-ascend 0.34.0rc2.dev315+g3a0a53115`. It exited 1 after 6 min 12 s, before any training step. `main` `5b337616` still has the
line. `main` moved 5 commits since the branch's parent and the script did not change, and #9595 now carries the same deletion, so the
branch was not rebased or pushed. It is still commit `a4411cb8`. Nothing was re-run on the branch tonight. Repeated tonight:
`bash -n` on the script at `a4411cb8` is clean, and verl's `check_pr_title.py` and `check_pr_description.py` accept this title and
this body as amended.

**What an NPU has shown for this change: nothing.** The script runs only in the nightly workflow. #9595's own CI skipped every leaf
E2E job, and `e2e_ascend.yml` has no VeOmni step. The evidence for the deletion is still the log analysis and the vLLM and vLLM-Ascend
sources listed below.

Read from the sources, not executed:

- vLLM-Ascend at `045f9af07` (the commit in the image), `vllm_ascend/core/scheduler_output.py` lines 18-19:
  `if not vllm_version_is("0.34.0"): from vllm.v1.core.sched.output import IterationDetails`.
- vLLM at tag `v0.34.0`: `vllm/v1/core/sched/output.py` does not contain `IterationDetails`.
- The runner's `packaging.version`: `Version("0.34.0+empty").public` is `0.34.0`, so the probe answers True for the
  image's real version and False for `0.30.0`.

**Not run:** `pre-commit run --all-files` (not installed on the runner), and anything on an NPU. The hook list has no
shell linter; the script was checked with `bash -n` only.

**The NPU check is the nightly job itself:** `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` (19:00 UTC wave of
`.github/workflows/nightly_ascend.yml`, on `verl:latest-vllm-a3-ubuntu`). What to look for in its log after this
change: no `ImportError: cannot import name 'IterationDetails'`, and `Training Progress: 100%|██████████| 15/15` in
the training step. The script runs under `set -xo pipefail` (line 1, since #9169), so the job's exit code follows the
trainer's: all three failures above exited 1. The job has no checking-script step, so a green conclusion means the
trainer exited 0, and the progress line is still worth reading.

**Not established.**

- Whether anything else in this job breaks on the new image after this point. The job died before its first step on six nights in
  a row by the waves (2026-12-23 to 2026-12-28), five of them read.
- #9595 also moves the Ascend Dockerfiles to a newer CANN base image. Once it merges, this job's first run is on a new image as
  well as a new script, so a later failure of this job need not have this cause.
- On the same image, three other vLLM nightly jobs (`grpo_qwen3_vl_8b_Instruct_fsdp2_vllm`, `grpo_qwen3_5_2b_fsdp2_vllm`,
  `grpo_qwen3_5_2b_fsdp_turbo_vllm`) die in vLLM's profile run with `EZ9999 ... The UB address accessed by the VEC
  instruction is not aligned`, in vLLM-Ascend's sampler ([158782155461](https://github.com/verl-project/verl/actions/runs/51390100788/job/158782155461),
  [158823354581](https://github.com/verl-project/verl/actions/runs/51401961058/job/158823354581),
  [158868345317](https://github.com/verl-project/verl/actions/runs/51414909643/job/158868345317)). That was the image's first night.
  On the CANN 9.3.0.P036 build the sibling vLLM jobs complete their 15 steps (2026-12-26 waves: the PPO and GSPO-30B jobs trained
  15/15; the GSPO-8B, Qwen3-VL and Qwen3.5-2B FSDP2 jobs are green by conclusion). The `EZ9999` crash is unrelated to this variable, and this
  job has not reached its own profile run yet.
- Two version conflicts that pip reports after the job's install step are left as they are:
  - The job installs `transformers==5.16.1` (what VeOmni's `pyproject.toml` asks pip users for), while vLLM-Ascend
    0.34.0 pins `==5.19.0`. vLLM 0.34.0 itself allows `>=5.16.1, <5.23.0`. #9436 moved
    `e2e_ppo_trainer_veomni_vllm_ascend.yml` to 5.19.0 and left this job at 5.16.1. Which one this job needs on the
    new image was not tested.
  - The image ships `huggingface-hub 1.33.0` while `vllm 0.34.0+empty` declares `>=2.0.0`. The two sibling jobs ran
    15/15 with it.

AI assistance: this branch and this description were prepared by an automated CI-triage agent (Claude) from job logs
and upstream sources. No human has reviewed the changed lines, and nothing was run on an NPU.

### API and Usage Example

No API or config change.

### Design & Code Changes

- `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh`: `export VLLM_VERSION=0.30.0` removed from
  the `npu` branch. One line.

Seen while tracing this, not addressed:

- `examples/grpo_trainer/run_qwen3_30b_veomni.sh:26` exports `VLLM_VERSION=0.23.0` on its `npu` branch, and the
  Ascend tutorial links it as the recipe for this model and engine. On the 0.34.0 image it takes the same import. No
  workflow runs it, and I could not check it against older images, so it is left to the maintainers; the same
  one-line deletion is the likely fix.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff-on-failure --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to the [CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: ...
- [ ] Once your PR is ready for CI, send a message in the [`ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in the [`verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8g-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try the [Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
