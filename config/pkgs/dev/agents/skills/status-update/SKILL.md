---
name: status-update
description: Use whenever the user asks for a status update, exec status, progress check, or overview of what is done and remaining across products, repositories, or features. Produces a short, executive-ready table of product/feature, goal, percent done, and ETA backed by real repo and issue state.
metadata:
  short-description: Concise table of products/features, goals, % done, and ETA
---

# Status Update

Give a concise executive status view grounded in current repository, issue, and CI state. Write for a product director, not an engineering log.

## Gather Facts First

- Check actual open and recently closed GitHub issues, recent commits across all contributors and agents (not only the current session), and active CI status before estimating progress.
- Measure `% Done` against the real end-state goal of the product or feature, not just the current subtask.

## Output Format

Lead directly with one compact Markdown table:

| Product / Feature | Goal | % Done | ETA |
| --- | --- | --- | --- |
| Example App | Plain-English end-state goal | 85% | 2 to 3h |

Follow with at most 3 short bullets only when needed to call out:
- Major items landed recently (with concrete numbers when available).
- Key remaining work or blockers.
- Biggest risk.

## Rules

- Keep it short. Use one row per active product or major feature, and group finished or quiet repos into one summary row (for example, `100%` / `Done`).
- Use plain product language. Avoid internal process jargon ("Wave 4", "Batch 7A", "Pass 2", "M4-B") and describe the actual user-facing capability or outcome instead.
- Give honest, concrete ETAs (`Done`, `30m`, `2 to 4h`, `1 to 2 days`, `Paused`, `Blocked on X`).
- Apply Humanizer: plain words, specific facts, no filler, no hype, and no em or en dashes.
