> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.

### What does this PR do?

Fixes a regression from #8825 (`64aef647`) that breaks the VeOmni engine on Ascend, and stops the job from hiding it.

`nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` passed on Nov 25 with 15 of 15 steps ([139445095259](https://github.com/verl-project/verl/actions/runs/45682122300/job/139445095259)) and has crashed at its first weight sync on every nightly since: Nov 26, the first nightly that carried #8825 ([140121309974](https://github.com/verl-project/verl/actions/runs/45881384854/job/140121309974)), Nov 27 ([140693461790](https://github.com/verl-project/verl/actions/runs/46054461946/job/140693461790)), Nov 28 ([141085705709](https://github.com/verl-project/verl/actions/runs/46179528286/job/141085705709)) and Nov 29 ([141459788260](https://github.com/verl-project/verl/actions/runs/46299139576/job/141459788260)). The traceback, abbreviated:

```
File "/__w/verl/verl/verl/workers/engine_workers.py", line 885, in update_weights
    per_tensor_param, peft_config = self.actor.engine.get_per_tensor_param(
File "/__w/verl/verl/verl/workers/engine/veomni/transformer_impl.py", line 711, in _export_per_tensor_param
    for name, tensor in export_weights(self.module, skip_frozen_ple=skip_frozen_ple)
TypeError: export_weights() got an unexpected keyword argument 'skip_frozen_ple'
```

**Why.** #8825 moved the VeOmni engine's weight export onto VeOmni's `export_weights` and calls it with `skip_frozen_ple`. That parameter exists only in the VeOmni revision #8825 pinned in `pyproject.toml` and `uv.lock`, `3336c403` (VeOmni PR #1497). The three Ascend workflows install VeOmni by URL and kept the previous revision, `9f533f46`, whose `export_weights(model)` takes one argument.

**What.**

1. Align the VeOmni revision in `nightly_ascend.yml`, `e2e_ppo_trainer_veomni_vllm_ascend.yml` and `e2e_sft_llm_ascend.yml` with `pyproject.toml`. This is the same change #8835 made for the previous VeOmni bump.
2. In `run_grpo_qwen3_30b_veomni_fsdp.sh`, enable `pipefail`. The script pipes the trainer into `tee`, so it exits with `tee`'s status: the four crashing runs above are all recorded as `success`, which is why the breakage did not show up for four nights. This is a separate commit and can be dropped from the PR on its own.

**Why this is not a duplicate.** #8858 has "VeOmni CI pin" in its title but only removes a `transformers==5.16.1` overlay from the GPU VeOmni workflows; it does not touch the Ascend pins. #8835 aligned the same three files for the previous revision and is merged. No open PR mentions `3336c403` or `skip_frozen_ple`.

### Checklist Before Starting

- [x] Search for similar PRs: https://github.com/verl-project/verl/pulls?q=is%3Apr+3336c403 , https://github.com/verl-project/verl/pulls?q=is%3Apr+skip_frozen_ple , https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+veomni+in%3Atitle
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)

### Test

**No NPU validation.** The fix was derived from job logs and from reading verl and the two pinned VeOmni revisions. VeOmni `3336c403` was not installed or executed here.

Evidence for the cause:

- The job installed `9f533f46`: its log has the pip command, `Cloning ... (to revision 9f533f46...)` and `Successfully installed veomni-0.1.12`.
- VeOmni `9f533f46`, `veomni/models/checkpoint/convert.py:386` is `def export_weights(model)`, with no keyword-only parameter and no `**kwargs`. VeOmni `3336c403`, line 436 of the same file, is `def export_weights(model, *, skip_frozen_ple: bool = False)`. I parsed both with `ast`: the call `export_weights(model, skip_frozen_ple=True)` fails to bind against the first, with the error text in the log, and binds against the second.
- `64aef647` is the only commit on the VeOmni engine path in `d577845e..8612d029`, the range between the last passing and the first failing nightly.
- Between the two revisions VeOmni advanced by 9 commits. Its `pyproject.toml` gained only an optional `hyper` extra, so the `--no-deps` install adds no new hard dependency.

Commands run locally, without NPU or torch:

- The three workflow files parse with `yaml.safe_load`. Each carries exactly one VeOmni revision, equal to `pyproject.toml:572` and `uv.lock`. `git grep 9f533f4613e8b3470fcc6b9b409c539e2391e6c1` finds nothing.
- `bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh`: clean.
- The script, with only its `LOG_DIR` line redirected to a temp directory and `python3` replaced by a stub, exits as follows:

  | script | trainer exits 1 | trainer exits 0 |
  |---|---|---|
  | unmodified `main` (`22a8903a`) | 0 | 0 |
  | this branch | 1 | 0 |

  The `tee`'d log is written in all four cases.

On 2026-11-30 the branch was rebased onto `1b0ab73b` (commits `43b3c282` and `44f4e70d`; `git range-diff` reports both as identical to the commits checked on 2026-11-29). `1b0ab73b` differs from `22a8903a` in one file, an example launch script (`examples/ascend_extras/grpo_trainer/run_qwen3_5_122b_a10b_32k_megatron.sh`). On the rebased branch only the text checks were repeated: `git grep` finds no `9f533f46`, the three workflows, `pyproject.toml` and `uv.lock` carry `3336c403` only, and `bash -n` is clean. The YAML parse and the stub-trainer run were **not** repeated. The Nov 29 job ([141459788260](https://github.com/verl-project/verl/actions/runs/46299139576/job/141459788260)) still cloned `9f533f46` and failed with the same `TypeError`.

Not run: the full pre-commit suite, and anything on NPU. The job that should verify this is `nightlyCI_grpo-qwen3-30b-veomni-fsdp_ascend` (19:00 UTC wave). #8825 reports GPU validation only, so that nightly is the first run of VeOmni `3336c403` on the Ascend image: the pin removes this TypeError by construction, and everything after the first weight sync is unverified. With the `pipefail` commit a failure there fails the job.

AI assistance: this branch was prepared by an automated agent (Claude) from nightly CI logs. No human has reviewed or run it yet.

### API and Usage Example

No API or config change. Ascend CI installs the VeOmni revision already selected by `pyproject.toml`.

### Design & Code Changes

- `.github/workflows/nightly_ascend.yml`, `e2e_ppo_trainer_veomni_vllm_ascend.yml`, `e2e_sft_llm_ascend.yml`: the VeOmni revision in the `pip install "veomni @ git+..."` line goes from `9f533f46...` to `3336c403...`. One line per file.
- `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_veomni_fsdp.sh`: `set -x` becomes `set -xo pipefail`. `-e` and `-u` are not added; the script's `gpu` branch leaves `CKPT_DIR` unset.

Seen while tracing this, not addressed:

- Five other scripts in `tests/special_npu/nightly_ci_ascend/` also end in `| tee` without `pipefail`. Their crash surfaces only through the checking-script step that follows. In [141052044463](https://github.com/verl-project/verl/actions/runs/46168724959/job/141052044463) the training step is recorded as `success` although the trainer crashed, and only the check step fails.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff-on-failure --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to [the CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: ...
- [ ] Once your PR is ready for CI, send a message in [the `ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in [the `verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8g-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try [the Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.
