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

# Review prompt and remote promo offers

`catalog.json` also supports two optional cloud-controlled sections:

## `reviewPrompt`

Controls Apple's native in-app review sheet (`requestReview`) triggered at calm completion moments (never during an active timer, never gated by a pre-prompt):

```json
"reviewPrompt": {
  "enabled": true,
  "minCompletedSessions": 3,
  "minDaysSinceInstall": 0,
  "cooldownDays": 90,
  "oncePerAppVersion": true
}
```

## `promoOffer`

Controls the random promotional offer sheet for non-Pro users. It is **fail-closed**: if omitted, `enabled` is `false`, `probability` is `0`, the user already has Pro, or the referenced RevenueCat Offering does not exist / cannot be loaded, nothing is shown.

```json
"promoOffer": {
  "enabled": true,
  "campaignID": "welcome-offer-v1",
  "offeringID": "promo_offer",
  "useMetric": "completedSessions",
  "minUses": 1,
  "maxUses": 6,
  "probability": 0.4,
  "cooldownHours": 72,
  "maxDisplays": 2,
  "triggerMoments": ["afterSession", "onForeground"]
}
```

- `campaignID`: Display counts and cooldowns are tracked per campaign. Change `campaignID` to start a new campaign.
- `offeringID`: The RevenueCat Offering identifier containing your discounted App Store product(s) attached to the `pro` entitlement. Original strikethrough price and percentage savings are computed automatically from real StoreKit prices compared against the `current` offering.
- `useMetric`: `"completedSessions"`, `"appOpens"`, or `"either"` (`max` of both).
- `minUses` / `maxUses`: Eligibility window (`minUses >= 1`; omit `maxUses` for no upper limit).
- `probability`: Random chance (`0.0`–`1.0`) per eligible trigger moment.
- `cooldownHours` / `maxDisplays`: Throttling per `campaignID`.
- `triggerMoments`: Any non-empty subset of `["afterSession", "onForeground"]`.
- Optional copy overrides: `badgeText` (≤ 40 chars), `headline` (≤ 120 chars), `subheadline` (≤ 240 chars). Omit them to use the app's built-in 10-language localized copy.
