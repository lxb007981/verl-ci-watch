> Branch auto-prepared by the nightly Ascend CI triage (log analysis only,
> no NPU validation). PR to be opened by a human after review.
>
> **Note 2026-12-10: written against SGLang v0.5.10 / v0.5.20. The nightly image now has v1.0.0 (#9134), where
> the script's `sed` patterns match nothing and the `SyntaxError` did not recur. The job now fails earlier, in
> `ServerArgs(**args)`, which `ci-fix/ascend-sglang-drop-enable-dp-attention` covers. Read the audit record
> before deciding whether this PR is still wanted.**

### What does this PR do?

Stops `nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend` from corrupting SGLang's source before the trainer starts.
Since the 2026-12-07 17:08 UTC wave every rollout worker of that job dies on `import sglang`:

```
File "/__w/verl/verl/verl/workers/rollout/sglang/sglang_rollout.py", line 25, in <module>
    from sglang.srt.weight_sync.utils import _preprocess_tensor_for_update_weights
  ...
File "/sglang/python/sglang/srt/layers/quantization/awq/awq.py", line 24, in <module>
    from sglang.srt.layers.quantization.unquant import UnquantizedLinearMethod
File "/sglang/python/sglang/srt/layers/quantization/unquant.py", line 320
    ) -> torch.Tensor:
    ^
SyntaxError: unmatched ')'
```

Job [146824410532](https://github.com/verl-project/verl/actions/runs/47875060061/job/146824410532)
(`main` `8fe1cc2a`, pod `10.0.4.172`, driver `25.5.1`). All 16 `WorkerDict.actor_rollout_ref_init_model()` tasks fail this
way four minutes in; no step runs. GitHub still records the training step as `success`, because the script pipes the
trainer into `tee` without `pipefail`; only the checking-script step fails, with `ValueError: 日志中无有效step`.

**Cause.** The first lines of `run_grpo_qwen3_30b_megatron_sglang_npu.sh` are a "temporary fix" for
sgl-project/sglang#26032. They comment out lines 314-318 of `unquant.py` **by line number** and rewrite two call sites:

```bash
FILE="/sglang/python/sglang/srt/layers/quantization/unquant.py"
sed -i '314,318s/^/        # /' "$FILE"
sed -i 's/weight=\[layer\.w13_weight\]/weight=[layer.w13_weight.transpose(1, 2)]/' "$FILE"
sed -i 's/weight=\[layer\.w2_weight\]/weight=[layer.w2_weight.transpose(1, 2)]/' "$FILE"
```

That was written against SGLang v0.5.10, the CANN 8.5.0 image, where lines 314-318 are:

```python
        if _is_npu:
            for weight_name in ["w13_weight", "w2_weight"]:
                weight = getattr(layer, weight_name)
                weight.data = weight.data.transpose(1, 2)
                weight.data = npu_format_cast(weight.data)
```

#8955 moved `latest-sglang-a3-ubuntu` to the CANN 9.1.0 image, which has SGLang v0.5.20. There the block is gone, and
lines 314-318 are a blank line and the first four lines of the signature of `_bf16_gemm_dispatch_impl`. Commenting them
out leaves the `)` on line 320 unmatched. The mirror the nightly pulls from picked the image up between 04:58 UTC on
Dec 7 (still the old one) and the 17:08 UTC wave. The two quick-start SGLang jobs do not carry this patch and import the
same file without trouble.

**Change.** Apply the three edits only when the block they were written for is in the file, and address the comment-out
by content instead of by line number. On the v0.5.10 layout the result is byte-identical to what the script produces
today. On any other layout the file is left alone and the script prints one line saying so.

**This does not turn the job green, and that is not what it claims.** With the `SyntaxError` gone, the job gets to
`verl/workers/rollout/sglang/http_server_engine.py:62` and fails there, as both quick-start SGLang jobs did tonight
([146864555093](https://github.com/verl-project/verl/actions/runs/47886402831/job/146864555093),
[146864555814](https://github.com/verl-project/verl/actions/runs/47886402831/job/146864555814)):
`ImportError: cannot import name 'admin_auth_headers' from 'sglang.srt.utils.auth'`. #9078 adapted verl's SGLang
integration to SGLang 1.0.0 (`sglang==1.0.0` in `pyproject.toml`); the image has v0.5.20. That gap is separate from
this PR and is not addressed here.

**Why this is not duplicating an existing PR.** On 2026-12-08 I read the file lists of the 51 open PRs that match
`nightly_ci_ascend`, `special_npu`, `unquant`, `26032`, `nightly_ascend` or `ascend sglang` in GitHub's search. None
changes this script. Searches for `unquant.py` and `26032` among PRs and issues return nothing. Query links are in the
checklist below.

**A smaller alternative.** If the v0.5.10 image is no longer supported anywhere, deleting the five lines is the smaller
change. This branch keeps the workaround for the layout it fits, so nothing regresses for anyone still running the
script against that image; the reviewer should pick.

### Checklist Before Starting

- [x] Search for similar PRs:
  [is:pr is:open unquant](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+unquant),
  [is:pr is:open 26032](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+26032),
  [is:pr is:open nightly_ci_ascend](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+nightly_ci_ascend),
  [is:pr is:open special_npu](https://github.com/verl-project/verl/pulls?q=is%3Apr+is%3Aopen+special_npu).
  None touches this script. Not a duplicate.
- [x] Format the PR title as `[{modules}] {type}: {description}` (This will be checked by the CI)
  - `[ci] fix: apply the SGLang #26032 workaround only where its block exists`
  - No API change, so no `[BREAKING]`.

### Test

**No NPU validation.** Nothing here was run on an NPU or inside the image. Everything below ran on a CPU runner on
2026-12-08, on this branch (commit `c6bcbb9d`, one commit on `main` `d8814ac5`), against the upstream `unquant.py`
fetched from the sgl-project/sglang tags `v0.5.10` and `v0.5.20` (GitHub API; the v0.5.20 copy was also fetched from
`raw.githubusercontent.com` and is byte-identical).

To reproduce the failure from `main` without an NPU:

```bash
FILE=$(mktemp -d)/unquant.py
curl -fsSL -o "$FILE" https://raw.githubusercontent.com/sgl-project/sglang/v0.5.20/python/sglang/srt/layers/quantization/unquant.py
sed -i '314,318s/^/        # /' "$FILE"          # main's first sed, lines 314-318 commented out
python -m py_compile "$FILE"                     # SyntaxError: unmatched ')'
```

**Patch block against the upstream files.** The block is the script's lines from `FILE=` to its end, cut out unchanged
and run with `bash`, with `FILE` pointing at a scratch copy. The result was compiled, never executed.

| script | upstream file | lines changed | compiles |
|---|---|---|---|
| `main` | v0.5.10 | 7 (314-318 commented; the two `weight=[...]` sites) | yes |
| `main` | v0.5.20 | 5 (314-318: the `_bf16_gemm_dispatch_impl` signature) | **no: `unmatched ')'`, line 320** |
| this branch | v0.5.10 | 7 | yes |
| this branch | v0.5.20 | 0 | yes |

- `main`'s result on v0.5.10 and this branch's result on v0.5.10 are byte-identical (`cmp`).
- This branch's result on v0.5.20 is byte-identical to the upstream file (`cmp`); the block prints
  `SGLang issue 26032 workaround does not apply: NPU MoE weight block not found in ...`.
- Same test on a copy of the v0.5.10 file with three lines inserted at the top, so the block starts at line 317: `main`
  comments out the wrong lines and the file no longer compiles (`'(' was never closed`); this branch still comments out
  317-321 and the file compiles.

```bash
bash -n tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh   # clean
python tests/special_sanity/check_license.py --directories .                            # exit 0
python tests/special_sanity/check_device_api_usage.py --directory ./verl                 # exit 0
python tests/special_sanity/check_import_boundaries.py --directory ./verl               # passed across 323 files
python tests/special_sanity/validate_structure.py                                       # Tests folder structure looks good
python -W error -m compileall -q . -x "(^|[\\/])(\.venv[^\\/]*|venv|\.git|verl[\\/]experimental[\\/]vla)([\\/]|$)"
python tests/special_sanity/check_pr_title.py        # with PR_TITLE set to the title above: valid
```

The `check_naming_conventions` hook's two greps (`veRL`; `Sglang|sgLang|sglAng|sglaNg|sglanG`) find nothing.
The hook list has no shell linter, so the script itself was checked only by `bash -n` and by running its block.

**Not run:** the full `pre-commit run --all-files`, and anything on an NPU.

**What is not established.**

- Whether SGLang v0.5.20 needs an equivalent workaround for #26032. The upstream issue was closed by GitHub's bot for
  inactivity on 2026-07-22, not by a linked fix. Read from the v0.5.20 source, not executed: `unquant.py` no longer
  contains `npu_format_cast` or the two `weight=[layer.w13_weight]` call sites, its NPU branch now calls
  `layer.w13_kernel.process_weights_after_loading(layer, "w13")`, and
  `NPUUnquantMoEMethod.process_weights_after_loading` only format-casts the weight (no transpose) while `apply` passes
  `transposed=False`. So the in-place transpose that caused #26032 is gone from that path. No verl job has run a weight
  update on it.
- Whether the transposed call sites this script rewrites exist elsewhere in v0.5.20. They are not in `unquant.py`.

**The NPU check is the nightly job itself:** `nightlyCI_grpo-qwen3-30b-megatron-sglang_ascend` (17:08 UTC wave of
`.github/workflows/nightly_ascend.yml`). What to look for in its log after this change: no `SyntaxError: unmatched ')'`.
Until the image carries SGLang 1.0.0, expect the 16 workers to fail at `http_server_engine.py:62` on the
`admin_auth_headers` import instead. Read the step's log, not its conclusion: the training step is recorded `success`
either way.

AI assistance: this branch and this description were prepared by an automated CI-triage agent (Claude) from job logs
and upstream sources. No human has reviewed the changed lines, and nothing was run on an NPU.

### API and Usage Example

No API or config change.

### Design & Code Changes

- `tests/special_npu/nightly_ci_ascend/run_grpo_qwen3_30b_megatron_sglang_npu.sh`: the three `sed` edits now run only
  `if grep -q 'weight\.data = npu_format_cast(weight\.data)' "$FILE"`. The comment-out is addressed as the range from
  `^        if _is_npu:$` to that line instead of `314,318`. The two substitutions are unchanged. An `else` branch prints
  one line. Ten lines added, three removed; nothing else in the script moves.

Seen while tracing this, not addressed:

- The script's last line is `"$@" | tee $LOG_DIR/$SCRIPT_NAME.log` under `set -x` with no `pipefail`, so a trainer
  crash leaves the training step at `success`. A separate branch covers the same defect in the VeOmni script
  (`ci-fix/ascend-veomni-pin-skip-frozen-ple`); it was left out of this change to keep it to one defect.

### Checklist Before Submitting

> [!IMPORTANT]
> Please check all the following items before requesting a review, otherwise the reviewer might deprioritize this PR for review.

- [ ] Read the [Contribute Guide](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md).
- [ ] Apply [pre-commit checks](https://github.com/verl-project/verl/blob/main/CONTRIBUTING.md#code-linting-and-formatting): `pre-commit install && pre-commit run --all-files --show-diff-on-failure --color=always`
- [ ] Add / Update [the documentation](https://github.com/verl-project/verl/tree/main/docs).
- [ ] Add unit or end-to-end test(s) to [the CI workflow](https://github.com/verl-project/verl/tree/main/.github/workflows) to cover all the code. If not feasible, explain why: ...
- [ ] Once your PR is ready for CI, send a message in the [`ci-request` channel](https://verl-project.slack.com/archives/C091TCESWB1) in the [`verl` Slack workspace](https://join.slack.com/t/verl-project/shared_invite/zt-3855yhg8g-CTkqXu~hKojPCmo7k_yXTQ). (If not accessible, please try the [Feishu group (飞书群)](https://applink.larkoffice.com/client/chat/chatter/add_by_link?link_token=772jd4f1-cd91-441e-a820-498c6614126a).)
- [ ] If your PR is related to the `recipe` submodule, please also update the reference to the submodule commit via `git submodule update --remote` or `cd recipe && git pull origin main`.
