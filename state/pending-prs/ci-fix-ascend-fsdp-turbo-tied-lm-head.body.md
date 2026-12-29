> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.

> [!IMPORTANT]
> **SUPERSEDED on 2026-12-30. Do not open a PR from this branch.**
> [verl-project/verl#9595](https://github.com/verl-project/verl/pull/9595) merged on 2026-12-29 (commit `24878524`). It removes the
> same two entries from this script and also fixes the E2E script `tests/special_npu/run_qwen3_5_2b_fsdp_turbo.sh`. On `main` the
> same night the job completed 5/5 steps with a non-zero gradient: job
> [162738781279](https://github.com/verl-project/verl/actions/runs/52592922512/job/162738781279) in run
> [52592922512](https://github.com/verl-project/verl/actions/runs/52592922512). A PR from this branch would re-apply a change that
> `main` already has. The text below is kept as the analysis behind the change. It was last amended on 2026-12-29 and still
> describes #9595 as open and the nightly job as not having trained on this image.

### What does this PR do?

Fixes `nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend`, the FSDP-Turbo job of `nightly_ci_ascend`. Its workers raise the
error below at the engine's first forward, and the job exits 1 before its first training step. Five nights in a row:

- job [161966669864](https://github.com/verl-project/verl/actions/runs/52365110815/job/161966669864), run
  [52365110815](https://github.com/verl-project/verl/actions/runs/52365110815): 2026-12-28 19:07 UTC wave, `main` `5b337616`
- job [161281424054](https://github.com/verl-project/verl/actions/runs/52157172114/job/161281424054), run
  [52157172114](https://github.com/verl-project/verl/actions/runs/52157172114): 2026-12-27 19:07 UTC wave, `main` `8cbf2fe2`
- job [160760139522](https://github.com/verl-project/verl/actions/runs/51994506828/job/160760139522), run
  [51994506828](https://github.com/verl-project/verl/actions/runs/51994506828): 2026-12-26 19:07 UTC wave, `main` `8cbf2fe2`
- job [160249097615](https://github.com/verl-project/verl/actions/runs/51833992812/job/160249097615), run
  [51833992812](https://github.com/verl-project/verl/actions/runs/51833992812): 2026-12-25 19:07 UTC wave, `main` `8fcf000b`
- job [159652827336](https://github.com/verl-project/verl/actions/runs/51649849308/job/159652827336), run
  [51649849308](https://github.com/verl-project/verl/actions/runs/51649849308): 2026-12-24 19:07 UTC wave, `main` `57e365a0`

```
File ".../torch/distributed/fsdp/_fully_shard/_fsdp_state.py", line 223, in _validate_no_duplicate_params
ValueError: Parameter 'lm_head.weight' is shared with a parameter already managed by another FSDP group. For shared/tied parameters, use fully_shard([module_a, module_b]) to place them in the same FSDP group.
```

All five ran on image `verl:latest-vllm-a3-ubuntu` with CANN 9.3.0.P036 and `torch 2.13.0+cpu`. In the 2026-12-27 and 2026-12-28 jobs
all 16 worker tracebacks come from `actor_rollout_ref_compute_log_prob`, the engine's first forward. The actor is given the same strategy
and the same plan as the reference. The job was last green on 2026-12-22
(job [157949275005](https://github.com/verl-project/verl/actions/runs/51144710825/job/157949275005), `main` `4323e8ec`), before the
image moved to the vLLM 0.34.0 / torch 2.13 stack. The script is unchanged since 2026-11-09 (#8561).

**Cause.** Qwen3.5-2B has `tie_word_embeddings: true`, so `lm_head.weight` is `model.language_model.embed_tokens.weight`. The
script's plan lists both modules in `fsdp_plan.apply_modules`:

```
model.language_model.embed_tokens:{}, model.language_model.layers.{*}:{}, lm_head:{}
```

FSDPTurbo calls `fully_shard` once per matched module and then on the root
(`fsdp_turbo/distributed/fully_shard_parallel/fully_shard_parallel.py`, `fully_shard_parallel_modules`), so `embed_tokens` and
`lm_head` become two FSDP units that manage one parameter. torch 2.12 added `FSDPState._validate_no_duplicate_params`, which rejects
that at the first forward. The check is absent at torch tags v2.10.0 and v2.11.0 and present at v2.12.0 and v2.13.0.

**Change.** Drop the two entries from `FSDP_APPLY_MODULES`, so the tied weight stays in the root FSDP unit. This is the layout verl's
plain FSDP2 path already produces for tied models: `_select_fsdp2_wrap_targets` in `verl/workers/engine/fsdp/utils/fsdp_utils.py`
leaves `embed_tokens` and `lm_head` unwrapped when `tie_word_embeddings` is set ("must not be wrapped separately").

Dropping only `lm_head` does not work: torch then raises the same error, this time naming the embedding (second row of the table below).

**Same model, same image tag and stack, same commits.** `nightlyCI_grpo_qwen3_5_2b_fsdp2_vllm_ascend` uses the plain FSDP2 strategy,
so its tied pair sits in the root unit. It passed on both `main` commits above: job
[161256773590](https://github.com/verl-project/verl/actions/runs/52149473531/job/161256773590), run
[52149473531](https://github.com/verl-project/verl/actions/runs/52149473531), 2026-12-27 18:04 UTC wave, and job
[160735955400](https://github.com/verl-project/verl/actions/runs/51986905954/job/160735955400), run
[51986905954](https://github.com/verl-project/verl/actions/runs/51986905954), 2026-12-26 18:04 UTC wave (both on `8cbf2fe2`); and job
[160224609863](https://github.com/verl-project/verl/actions/runs/51826316515/job/160224609863), run
[51826316515](https://github.com/verl-project/verl/actions/runs/51826316515), 2026-12-25 18:04 UTC wave (on `8fcf000b`). Its engine is not FSDPTurbo,
so this is evidence for the layout, not for this job's path.

**Duplicate-work checks. No longer clear: PR #9595 makes this change.** The record below is what the text and file-list searches
found from 2026-12-26 to 2026-12-28, before #9595 was opened. verl's contribution policy asks for the same check, and its result today
is that this branch duplicates an open PR.

- Text (2026-12-26 to 2026-12-28): no issue or PR in verl-project/verl contains the error text ("already managed by another FSDP group", "lm_head.weight is
  shared"), and no open PR mentions `FSDP_APPLY_MODULES`.
- File lists: the 32 open PRs that match `fsdp turbo`, `FSDPTurbo`, `fsdp_turbo` or `turbo_config` (30 read on 2026-12-28, #9459 and
  #9406 on 2026-12-27) and the ten open PRs that mention `tie_word_embeddings` (#9459, #9406, #9329, #7835, #4551, #4174, #7503,
  #7960, #7341, #7483; read on 2026-12-27, none updated since). None of them makes this change.
- **One open PR edits this script, elsewhere.** #8057 (open since 2026-09-29, last updated 2026-10-08, currently conflicting) adds
  `fsdp_plan.pin_memory=False` to the `ACTOR` and `REF` arrays. Its hunk does not touch `FSDP_APPLY_MODULES` and does not address
  this failure. The two changes are in different parts of the file.
- **Eleven open PRs edit `verl/workers/engine/fsdp/fsdp_turbo_impl.py`:** #9584, #9543, #9502, #9132, #9387, #9188, #8818, #9455,
  #9464, #9494 and #9247. Their hunks were read on 2026-12-28. They change weight loading, expert and quantization paths, offload
  defaults and Kimi-specific code. None changes how `apply_modules` is applied or how shared parameters are wrapped. This branch does
  not touch that file.

Query links are in the checklist below.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:pr is:open "already managed by another FSDP group"](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+%22already+managed+by+another+FSDP+group%22),
  [is:issue is:open "already managed by another FSDP group"](https://github.com/verl-project/verl/issues?q=is%3Aissue+is%3Aopen+%22already+managed+by+another+FSDP+group%22),
  [is:pr is:open run_grpo_qwen3_5_2b_fsdp_turbo](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+run_grpo_qwen3_5_2b_fsdp_turbo),
  [is:pr is:open tie_word_embeddings](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+tie_word_embeddings).
  As of 2026-12-28, none makes this change. On 2026-12-29 the search that finds it is by another job's terms:
  [is:pr is:open IterationDetails](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+IterationDetails), which returns
  only #9595.
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[ci, fsdp] fix: keep tied embed_tokens and lm_head in one FSDP unit in the Qwen3.5-2B FSDP-Turbo nightly`
  - No API change, so no `[BREAKING]`.

### Test

**No NPU validation.** Nothing was run on an NPU or inside the image. The evidence is the job logs, the torch and FSDPTurbo sources,
and CPU runs on an x86_64 runner on 2026-12-26.

1. `bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_5_2b_fsdp_turbo_npu.sh`: clean.

2. **The plan.** `FSDP_APPLY_MODULES` was evaluated by bash on `main` and on this branch, then matched with the semantics of
   FSDPTurbo's `module_name_match` against the module names the patterns can reach (24 language-model layers, 24 visual blocks, and
   `patch_embed`, `pos_embed`, `embed_tokens`, `lm_head`). `main`: 6 patterns, 52 FSDP units. This branch: 4 patterns, 50 units. The
   only difference is that `model.language_model.embed_tokens` and `lm_head` are no longer units.

3. **FSDP2 reproduction.** A toy model with a tied `lm_head.weight`, wrapped the way FSDPTurbo wraps (one `fully_shard` per selected
   module, then the root), on a 2D mesh (dp=2, fsdp=2) on CPU with gloo and 4 processes. One forward and one backward. Each rank's
   gradient shard is compared with a single-process run of the same tied model on the same batch.

   | plan | torch 2.10.0+cpu | torch 2.13.0+cpu |
   |---|---|---|
   | `main` | Runs, but breaks the tie: the two names become two parameters with separate gradients. Neither copy holds the tied gradient (relative error 0.67 to 1.0 on one FSDP rank; on the other rank one copy gets no gradient at all). The two copies add up to the reference (error 0), but nothing sums them. | `ValueError`, the job's message |
   | `lm_head` entry dropped only | Same as `main` | `ValueError: Parameter 'model.embed_tokens.weight' is shared ...` |
   | this branch | Every gradient equals the reference (relative error 0) | Every gradient equals the reference (relative error 0) |

   The parameter names in the table are the toy model's. They stand for the job's `model.language_model.embed_tokens.weight` and
   `lm_head.weight`.

   With this branch's layout, `lm_head.weight is embed_tokens.weight` inside `forward`, and `state_dict()` lists both names, so the
   weight sync still sees `lm_head.weight`.

   Limits of this run. It is a toy model on CPU. FSDPTurbo was read, not run, and its extra options (`reshard_after_forward`, mixed
   precision, CPU offload, hook modules) are not reproduced. The torch 2.10 column is not a measurement of the nightly runs that
   passed on that version; it only shows what the old plan does to a tied weight there.

4. verl's PR gates, run locally through `tests/special_sanity/check_pr_title.py` and `check_pr_description.py` with the title and
   this body: both accept (`PR title is valid`, modules `ci`, `fsdp`, type `fix`; `'### What does this PR do?' section has been
   filled out`). The gates read their input from environment variables, so a small local wrapper set those in-process.

**Not run:** `pre-commit run --all-files`, and anything on an NPU or with FSDPTurbo itself.

**Re-checked on 2026-12-27.** The job failed a third time with the same error on `main` `8cbf2fe2`. The branch was rebased onto
`8cbf2fe2` and is now commit `a1744596`. Its script is byte-identical to the fork's previous head `16a454fe` (same git blob).
`16a454fe` has the author date and the one-file, +5/−3 change of `fc0cf506`, the commit the 2026-12-26 checks ran on, which is no
longer on the fork. So items 2 and 3 were not repeated. Repeated on `a1744596`: `bash -n` clean, and the two PR gates accept this
title and this body.

**Re-checked on 2026-12-28.** The job failed a fourth time with the same error. `main` is still `8cbf2fe2`, the branch's parent, so
the branch was not rebased or pushed; it is still commit `a1744596`. Repeated on it: `bash -n` clean, and the two PR gates accept
this title and this body. Items 2 and 3 were not repeated.

**Re-checked on 2026-12-29. The job failed a fifth time with the same error**, on `main` `5b337616`
(job [161966669864](https://github.com/verl-project/verl/actions/runs/52365110815/job/161966669864)). `main` moved 5 commits since the
branch's parent and neither FSDP-Turbo script changed, so the branch was not rebased or pushed; it is still commit `a1744596`.
Nothing was re-run on the branch tonight, and items 2 and 3 were not repeated. Repeated tonight: `bash -n` on the script at
`a1744596` is clean, and verl's `check_pr_title.py` and `check_pr_description.py` accept this title and this body as amended.

**What an NPU has now shown, in #9595's CI and not from this branch.** Run [52260451486](https://github.com/verl-project/verl/actions/runs/52260451486),
job [161734808310](https://github.com/verl-project/verl/actions/runs/52260451486/job/161734808310), on #9595's head merged into `main`
`414dbe46`, on the same stack as the nightly (CANN 9.3.0.P036, `torch 2.13.0+cpu`, `vllm 0.34.0+empty`, `vllm-ascend
0.34.0rc2.dev315+g3a0a53115`). The E2E script exported the four-pattern plan and reached `Training Progress: 100%|██████████| 1/1`, with
no duplicate-parameter error. Two things to know about that run:

- It is the E2E script, not the nightly one, with one step. The nightly job has still not completed a training step on this image.
- The step had no training signal: every reward was 0 (`critic/score/mean 0.0`) because every response was cut at the script's
  default `MAX_RESPONSE_LENGTH=128` (`response_length/mean 128.0`, `clip_ratio 1.0`). So `actor/pg_loss` and `actor/grad_norm` are
  exactly `0.0`. The run shows the layout builds and runs through the weight sync. It does not show a non-zero gradient reaching the
  tied weight; item 3 is still the only check of that.

**The NPU check is the nightly job itself:** `nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend` (19:00 UTC wave of
`.github/workflows/nightly_ascend.yml`, image `verl:latest-vllm-a3-ubuntu`). The job has no checking-script step, and the script uses
`set -xeuo pipefail`, so its exit code is meaningful. After this change expect no `ValueError: Parameter 'lm_head.weight' is shared`,
and `Training Progress: 100%|██████████| 5/5`.

**Not established.**

- Nothing has changed since 2026-12-26 for the nightly job: it has not completed a training step on the torch 2.13 image, on five
  nights. Everything after the first
  forward is unverified there: the
  training steps, the weight sync through FSDPTurbo's `export_hf_weights`, and memory. The tied weight is 248,320 x 2,048, about
  1.0 GB in bf16. It is now held unsharded by the root unit for the root's forward, instead of by two units one after the other.
- The job clones FSDPTurbo without a pin. The source read was gitcode HEAD `9ad2e036` (2026-12-26), which is later than the commit
  the job ran on.
- Paths specific to FSDPTurbo and verl's fused kernels (`set_fused_overrides`, `export_hf_weights`) were not exercised.

AI assistance: this branch and this description were prepared by an automated CI-triage agent (Claude) from job logs, upstream
sources and CPU runs. No human has reviewed the changed lines, and nothing was run on an NPU.

### API and Usage Example

No API or config change. The job's FSDP units change: `lm_head` and `embed_tokens` are now part of the root unit.

### Design & Code Changes

- `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_5_2b_fsdp_turbo_npu.sh`: two entries removed from `FSDP_APPLY_MODULES`, with a
  four-line comment.

Seen while tracing this, not changed:

- `tests/special_npu/run_qwen3_5_2b_fsdp_turbo.sh` has the same plan for the same model. **Correction of 2026-12-29:** an earlier
  version of this text said no workflow runs it. It is step-02 of the VLM job of `e2e_ascend.yml`, which PR CI calls through
  `precision-test-npu.yml`, and it fails the same way on `main`: job
  [160407714227](https://github.com/verl-project/verl/actions/runs/51877625469/job/160407714227) in run
  [51877625469](https://github.com/verl-project/verl/actions/runs/51877625469). #9595 fixes it as well; this branch does not.
- `examples/grpo_trainer/run_qwen3_5_27b_fsdp_turbo.sh` and `examples/ascend_extras/grpo_trainer/run_deepseek_v4_flash_fsdp_turbo.sh`
  list `embed_tokens` and `lm_head` too. They are exposed only if their model ties its embeddings, which was not checked.
- `FSDPTurboEngineWithLMHead` could drop the two patterns for any tied model, which would cover every script. That is engine code the
  triage cannot run, so it is left for the maintainers to decide.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff-on-failure --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to [the CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: the change is in the nightly script itself, which the `nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend` job runs.
- [ ] Once your PR is ready for CI, send a message in the [`ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in the [`verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try the [Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
