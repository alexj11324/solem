# Free and Pro access

Edit `catalog.json` to change access. A theme’s `access` can be `free` or `pro`. The `features` object uses the same values:

```json
"features": {
  "autoStart": "free",
  "advancedStats": "free"
}
```

`autoStart` controls access to the option to start one timed focus session after a break. A completed focus session always waits for the user to choose a break. `advancedStats` covers monthly and yearly statistics. Missing feature settings default to free. The validator rejects invalid access values and requires Simplex Noise to stay available for free.

If a theme omits `access`, the app uses the same defaults as a first launch without a downloaded catalog. Simplex Noise and Dusk are free. Other themes require Pro. A valid downloaded catalog takes precedence for themes and features it configures. The Free and Pro columns on the subscription page reflect the current catalog and count all available themes in the Pro column.

Run `Content/publish.sh` from the repository root to validate the catalog. Its output lists the free themes and feature settings. Run `Content/publish.sh --publish` when ready to update the published catalog.
