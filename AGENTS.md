# AGENTS.md

## Execution & Bias for Action
- **Execute directly, do not ask unnecessary confirmation questions**: When the user asks for something or points out an issue/reminder, act on it immediately without asking "why" or "should I do this?". If you identify an obviously necessary follow-up step (such as bumping a version, adding a required compliance toggle, or deploying a fix), execute it directly and report the completed result concisely afterward.

## App Store release
- **Automatic release after App Review is required for every Solem App Store version.** In App Store Connect, select “Automatically release this version” (`AFTER_APPROVAL`) and verify the saved setting before submitting for review. Do not choose manual release or a scheduled release date. This requirement does not bypass review or pre-submission checks.
