> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.

### What does this PR do?

Fixes `nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend`, the FSDP-Turbo job of `nightly_ci_ascend`. On `main` all 16
actor workers raise this at their first forward, and the job exits 1 before any training step:

```
File ".../torch/distributed/fsdp/_fully_shard/_fsdp_state.py", line 223, in _validate_no_duplicate_params
ValueError: Parameter 'lm_head.weight' is shared with a parameter already managed by another FSDP group. For shared/tied parameters, use fully_shard([module_a, module_b]) to place them in the same FSDP group.
```

Job [159652827336](https://github.com/verl-project/verl/actions/runs/51649849308/job/159652827336)
(run [51649849308](https://github.com/verl-project/verl/actions/runs/51649849308), 2026-12-24 19:07 UTC wave, `main`
`57e365a0`, image `verl:latest-vllm-a3-ubuntu`: CANN 9.3.0.P036, `torch 2.13.0+cpu`, `vllm 0.34.0+empty`). The first
worker error is at log line 4173, the trainer's at 5224.

**Cause.** Qwen3.5-2B has `tie_word_embeddings: true`, so `lm_head.weight` is
`model.language_model.embed_tokens.weight`. The script's plan lists both modules in `fsdp_plan.apply_modules`:

```
model.language_model.embed_tokens:{},model.language_model.layers.\{*\}:{},lm_head:{}
```

FSDPTurbo calls `fully_shard` once per matched module and then on the root (`fully_shard_parallel_modules`), so
`embed_tokens` and `lm_head` become two FSDP units that manage one parameter. torch 2.12 added
`FSDPState._validate_no_duplicate_params`, which rejects that at the first forward. The check is absent at tags
v2.10.0 and v2.11.0 and present at v2.12.0 and v2.13.0.

The job was last green on 2026-12-22 with the same plan, on `torch 2.10.0`
([157949275005](https://github.com/verl-project/verl/actions/runs/51144710825/job/157949275005), CANN 9.2.1, 5/5
steps). The next night was the first on the vLLM 0.34.0 image, which carries torch 2.13. The job died earlier that
night, in vLLM's profile run, so this error stayed hidden until the CANN 9.3.0.P036 image (#9471) let vLLM start.

**Change.** Drop the two entries from `FSDP_APPLY_MODULES`, so the tied weight stays in the root FSDP unit. That is
the layout `apply_fsdp2` already produces for tied models: `_select_fsdp2_wrap_targets` leaves `embed_tokens` and
`lm_head` unwrapped when `tie_word_embeddings` is set. Dropping only `lm_head` does not help, because the weight is
then shared between the `embed_tokens` unit and the root (shown in the table below).

**Same night, same model, same image.** `nightlyCI_grpo_qwen3_5_2b_fsdp2_vllm_ascend` uses the plain FSDP2 strategy
with `use_fused_kernels: True`, so its tied pair sits in the root unit. It passed with 5/5 steps:
job [159620562454](https://github.com/verl-project/verl/actions/runs/51640154278/job/159620562454), run
[51640154278](https://github.com/verl-project/verl/actions/runs/51640154278), 18:04 UTC wave, same commit and image.

**Why this is not duplicating an existing PR** (checked 2026-12-25).

- No issue or PR in verl-project/verl contains the error text.
- No open PR names this script. #8057 edits other lines of it (offload `pin_memory=False`) and leaves
  `FSDP_APPLY_MODULES` unchanged, so the two changes do not overlap.
- #7835 is about meta-device init for tied-embedding models on the native FSDP2 path, a different problem; it changes
  `verl/utils/fsdp_utils.py` and `fsdp/transformer_impl.py` only.
- #9459 and #9406 match the keywords `fsdp_turbo` and `tie_word_embeddings` but change `fsdp/transformer_impl.py` only.

Query links are in the checklist below.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:pr is:open "already managed by another FSDP group"](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+%22already+managed+by+another+FSDP+group%22),
  [is:issue is:open "already managed by another FSDP group"](https://github.com/verl-project/verl/issues?q=is%3Aissue+is%3Aopen+%22already+managed+by+another+FSDP+group%22),
  [is:pr is:open fsdp_turbo tie_word_embeddings](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+fsdp_turbo+tie_word_embeddings),
  [is:pr is:open run_grpo_qwen3_5_2b_fsdp_turbo](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+run_grpo_qwen3_5_2b_fsdp_turbo),
  [is:pr is:open tie_word_embeddings](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+tie_word_embeddings).
  None makes this change.
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[ci, fsdp] fix: keep tied embed_tokens and lm_head in one FSDP unit in the Qwen3.5-2B FSDP-Turbo nightly`
  - No API change, so no `[BREAKING]`.

### Test

**No NPU validation.** Nothing was run on an NPU or inside the image. The evidence is the job logs, the torch and
FSDPTurbo sources, and CPU runs on an x86_64 runner on 2026-12-25.

1. **The edited plan.** The variable is evaluated by bash as the script defines it, parsed with hydra-core 1.3.8's
   override parser (the image's version) and matched with FSDPTurbo's `module_name_match` against a Qwen3.5 module
   tree. `main` gives 6 patterns and 52 FSDP units; this branch gives 4 patterns and 50 units. The only difference:
   `model.language_model.embed_tokens` and `lm_head` are no longer units.

2. **FSDP2 reproduction.** A toy model with a tied `lm_head.weight`, wrapped the way FSDPTurbo wraps (one
   `fully_shard` per matched module, then the root) on a 2D (dp=2, fsdp=2) CPU mesh with gloo and 4 processes. One
   forward, one backward. Gradients are compared with a single-process run of the same tied model on the same input.

   | plan | torch 2.10.0+cpu | torch 2.13.0+cpu |
   |---|---|---|
   | `main` | runs. Two separate sharded copies; neither gradient is proportional to the reference (best-fit relative error 1.59 and 0.68) | `ValueError`, the job's message |
   | `lm_head` entry dropped only | not run | `ValueError: Parameter 'model.embed_tokens.weight' is shared ...` |
   | this branch | every gradient equals the reference (relative error 0) | every gradient equals the reference (relative error 0) |

   With this branch's layout, `lm_head.weight is embed_tokens.weight` holds inside `forward` and is a plain unsharded
   `Parameter`. `state_dict()` still lists both `lm_head.weight` and `model.embed_tokens.weight`, so the weight sync
   keeps sending both names. The 2.10 row is a toy model on CPU. It is not a measurement of past nightly runs; it only
   shows that the old layout should not be brought back by pinning torch.

3. **Checks on the branch:**

```bash
bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_5_2b_fsdp_turbo_npu.sh   # clean
python3 tests/special_sanity/check_pr_title.py        # PR_TITLE set to the title above: valid
python3 tests/special_sanity/check_pr_description.py  # this body in a PR event file: accepted
python3 tests/special_sanity/check_license.py --directories .   # exit 0 (it scans .py files only)
```

**Not run:** `pre-commit run --all-files`, and anything on an NPU or with FSDPTurbo itself. The reproduction calls
`fully_shard` directly. FSDPTurbo's wrap loop was read from its source (`fully_shard_parallel_modules`), and its
matcher was run, but the package was not executed.

**The NPU check is the nightly job itself:** `nightlyCI_grpo_qwen3_5_2b_fsdp_turbo_vllm_ascend` (19:00 UTC wave of
`.github/workflows/nightly_ascend.yml`, image `verl:latest-vllm-a3-ubuntu`). The job has no checking-script step, and
the script uses `set -xeuo pipefail`, so its exit code is meaningful. After this change expect no `ValueError:
Parameter 'lm_head.weight' is shared`, and `Training Progress: 100%|██████████| 5/5`.

**Not established.**

- The job has not completed a training step on the torch 2.13 image. Everything after the first forward is unverified
  there: the training steps, the weight sync through FSDPTurbo's `export_hf_weights`, and memory with the embedding
  table in the root unit under CPU offload.
- The job clones FSDPTurbo without a pin. The sources read were at gitcode HEAD `09dd734f` (2026-12-25), which is
  later than the commit the job ran on.
- verl's fused LM head reads `lm_head.weight` directly (`fused_lm_head_forward`). It gets the root unit's unsharded
  weight with this layout. That was checked in the toy model by reading the parameter inside `forward`, not through
  verl's fused kernels.

AI assistance: this branch and this description were prepared by an automated CI-triage agent (Claude) from job logs,
upstream sources and CPU runs. No human has reviewed the changed lines, and nothing was run on an NPU.

### API and Usage Example

No API or config change. The job's FSDP units change: `lm_head` and `embed_tokens` are now part of the root unit.

### Design & Code Changes

- `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_5_2b_fsdp_turbo_npu.sh`: two entries removed from
  `FSDP_APPLY_MODULES`, with a four-line comment.

Seen while tracing this, not changed:

- `tests/special_npu/run_qwen3_5_2b_fsdp_turbo.sh` has the same plan for the same model and takes the same error on
  torch >= 2.12. No workflow runs it.
- Four example scripts list both modules too: `examples/grpo_trainer/run_qwen3_5_27b_fsdp_turbo.sh`,
  `examples/grpo_trainer/run_qwen3_5_35b_fsdp_turbo.sh`,
  `examples/ascend_extras/grpo_trainer/run_deepseek_v4_flash_fsdp_turbo.sh` and
  `examples/ascend_extras/grpo_trainer/run_qwen4_35b_fsdp_turbo.sh`. They are exposed only if their model ties its
  embeddings. Qwen3.5-35B-A3B does not (`tie_word_embeddings: false`); the other three were not checked.
- `FSDPTurboEngineWithLMHead` could drop the two patterns for any tied model, which would cover every script. That is
  engine code I cannot run, so it is left for the maintainers to decide.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff-on-failure --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to [the CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: ...
- [ ] Once your PR is ready for CI, send a message in the [`ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in the [`verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8g-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try the [Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
