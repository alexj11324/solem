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

Auto-repeat is free. The old autoStart and intervals keys remain for catalog compatibility. The advancedStats key controls month and year views.

`projectInsights` controls custom tags and the **Peak focus hours** chart in **Stats → Week**. Everyone can use Work, Study and Reading and compare each week’s focus time by tag with the previous week. Changing access preserves tags and session history.

Custom tags and peak focus hours require Pro by default. Simplex Noise must stay free.

If a theme omits `access`, the app uses the same defaults as a first launch without a downloaded catalog. Simplex Noise and Dusk are free. Other themes require Pro. A valid downloaded catalog takes precedence for themes and features it configures. The Free and Pro columns on the subscription page reflect the current catalog and count all available themes in the Pro column.

Run `Content/publish.sh` from the repository root to validate the catalog. Its output lists the free themes and feature settings. Run `Content/publish.sh --publish` when ready to update the published catalog.
