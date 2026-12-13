# Free and Pro access

Edit `catalog.json` to change access. A theme’s `access` can be `free` or `pro`. The `features` object uses the same values:

```json
"features": {
  "autoStart": "free",
  "advancedStats": "free",
  "intervals": "pro",
  "projectInsights": "pro"
}
```

`intervals` controls focus periods and breaks within one timed session. Regular countdowns, unlimited focus and standalone breaks remain free. `autoStart` controls the separate option to start one timed focus session after a standalone break. `advancedStats` covers monthly and yearly statistics.

`projectInsights` controls custom tags and the **Peak focus hours** chart in **Stats → Week**. Everyone can use Work, Study and Reading and compare each week’s focus time by tag with the previous week. Changing access preserves tags and session history.

On first launch without a catalog, or when an older catalog omits a key, `intervals` and `projectInsights` default to Pro. `autoStart` and `advancedStats` default to free. Set either Pro feature to `free` to open it to everyone. The validator rejects invalid access values and requires Simplex Noise to stay available for free.

If a theme omits `access`, the app uses the same defaults as a first launch without a downloaded catalog. Simplex Noise and Dusk are free. Other themes require Pro. A valid downloaded catalog takes precedence for themes and features it configures. The Free and Pro columns on the subscription page reflect the current catalog and count all available themes in the Pro column.

Run `Content/publish.sh` from the repository root to validate the catalog. Its output lists the free themes and feature settings. Run `Content/publish.sh --publish` when ready to update the published catalog.
