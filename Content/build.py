"""Build a static Solem catalog in a new or empty public directory."""

import argparse
import hashlib
import json
import math
from pathlib import Path, PurePosixPath
import re
from tempfile import TemporaryDirectory


SOURCE = Path(__file__).resolve().with_name("catalog.json")
REPO = SOURCE.parent.parent
KEY = re.compile(r"[A-Za-z0-9_-]{1,96}")
THEME_FIELDS = {"id", "engine", "title", "accent", "speed", "orb"}
BADGE_FIELDS = {"id", "rule", "target", "title", "caption", "art"}
ACCESS_VALUES = ("free", "pro")
FEATURE_KEYS = {"autoStart", "advancedStats", "focusStats", "intervals", "projectInsights", "cloudSync", "appleHealth", "systemAlarm"}
REVIEW_PROMPT_FIELDS = {"enabled", "minCompletedSessions", "minDaysSinceInstall", "cooldownDays", "oncePerAppVersion"}
PROMO_OFFER_REQUIRED = {
    "enabled", "campaignID", "offeringID", "useMetric", "minUses",
    "probability", "cooldownHours", "maxDisplays", "triggerMoments",
}
PROMO_OFFER_OPTIONAL = {"maxUses", "badgeText", "headline", "subheadline"}
PROMO_USE_METRICS = ("completedSessions", "appOpens", "either")
PROMO_TRIGGER_MOMENTS = ("afterSession", "onForeground")
MAX_ASSET_BYTES = 4 * 1024 * 1024
MAX_TOTAL_ASSET_BYTES = 40 * 1024 * 1024
MAX_MANIFEST_BYTES = 512 * 1024

# Match SolemThemeEngine and preserve the rules used to earn existing awards.
THEME_ENGINES = {
    "simplexNoise", "amberSun", "paperTexture", "flutedGlass", "water", "imageDithering",
    "halftoneDots", "halftoneCmyk", "lensDistortion", "heatmap", "liquidMetal", "gemSmoke",
    "meshGradient", "staticMeshGradient", "staticRadialGradient", "sphereDithering",
    "grainGradient", "dotOrbit", "dotGrid", "warp", "spiral", "swirl", "waves", "neuroNoise",
    "perlinNoise", "voronoi", "pulsingBorder", "metaballs", "colorPanels", "smokeRing",
    "godRays", "dusk",
}
BUILTIN_BADGE_RULES = {
    f"{rule}-{target}": (rule, target)
    for rule, targets in (("sessions", (1, 10, 50, 100)), ("hours", (1, 5, 25, 100)), ("streak", (3, 7, 14, 30)))
    for target in targets
}
BUILTIN_BADGE_RULES["christmas-2026"] = ("date", 20812)
TEXTURED_ENGINES = {
    "paperTexture", "flutedGlass", "water", "imageDithering", "halftoneDots",
    "halftoneCmyk", "lensDistortion", "heatmap", "liquidMetal", "gemSmoke",
}


def unique_object(pairs):
    result = {}
    for name, value in pairs:
        if name in result:
            raise ValueError(f"Duplicate catalog field: {name}")
        result[name] = value
    return result


def require_fields(record, required, optional, label):
    if not isinstance(record, dict) or not required <= record.keys() <= required | optional:
        raise ValueError(f"Unexpected or missing fields in {label}")


def is_text(value):
    return isinstance(value, str) and bool(value.strip())


def is_catalog_text(value, max_length=500):
    # Counting Unicode code points gives a conservative bound on Swift characters.
    return is_text(value) and len(value) <= max_length


def validate_review_prompt(review):
    require_fields(review, REVIEW_PROMPT_FIELDS, set(), "reviewPrompt")
    if (not isinstance(review["enabled"], bool)
            or not isinstance(review["oncePerAppVersion"], bool)
            or type(review["minCompletedSessions"]) is not int
            or not 1 <= review["minCompletedSessions"] <= 1000
            or type(review["minDaysSinceInstall"]) is not int
            or not 0 <= review["minDaysSinceInstall"] <= 365
            or type(review["cooldownDays"]) is not int
            or not 1 <= review["cooldownDays"] <= 3650):
        raise ValueError("Invalid reviewPrompt configuration")


def validate_promo_offer(promo):
    require_fields(promo, PROMO_OFFER_REQUIRED, PROMO_OFFER_OPTIONAL, "promoOffer")
    if not isinstance(promo["enabled"], bool):
        raise ValueError("promoOffer.enabled must be a boolean")
    for field in ("campaignID", "offeringID"):
        if not isinstance(promo[field], str) or not KEY.fullmatch(promo[field]):
            raise ValueError(f"Invalid promoOffer.{field}: {promo[field]!r}")
    if promo["useMetric"] not in PROMO_USE_METRICS:
        raise ValueError("promoOffer.useMetric must be completedSessions, appOpens, or either")
    min_uses = promo["minUses"]
    max_uses = promo.get("maxUses")
    probability = promo["probability"]
    cooldown_hours = promo["cooldownHours"]
    max_displays = promo["maxDisplays"]
    moments = promo["triggerMoments"]
    if (type(min_uses) is not int or not 1 <= min_uses <= 1000
            or (max_uses is not None and (type(max_uses) is not int or not min_uses <= max_uses <= 10_000))
            or not is_number(probability) or not 0.0 <= probability <= 1.0
            or type(cooldown_hours) is not int or not 0 <= cooldown_hours <= 8760
            or type(max_displays) is not int or not 1 <= max_displays <= 20
            or not isinstance(moments, list) or not moments
            or any(not isinstance(m, str) or m not in PROMO_TRIGGER_MOMENTS for m in moments)
            or len(set(moments)) != len(moments)):
        raise ValueError("Invalid promoOffer configuration")
    for field, limit in (("badgeText", 40), ("headline", 120), ("subheadline", 240)):
        value = promo.get(field)
        if value is not None and not is_catalog_text(value, limit):
            raise ValueError(f"Invalid promoOffer.{field}")


def is_number(value):
    return type(value) is int or (type(value) is float and math.isfinite(value))


def require_id(record, seen):
    item_id = record["id"]
    if not isinstance(item_id, str) or not KEY.fullmatch(item_id) or item_id in seen:
        raise ValueError(f"Invalid or duplicate catalog ID: {item_id!r}")
    seen.add(item_id)


def asset_references(catalog):
    themes = catalog["themes"]
    badges = catalog["badges"]
    if not isinstance(themes, list) or not isinstance(badges, list):
        raise ValueError("Themes and badges must be arrays")
    if not 1 <= len(themes) <= 128 or not 1 <= len(badges) <= 256:
        raise ValueError("A catalog can contain 1–128 themes and 1–256 badges")

    references = set()
    theme_ids = set()
    for theme in themes:
        require_fields(theme, THEME_FIELDS, {"texture", "dark", "access"}, "theme")
        require_id(theme, theme_ids)
        engine = theme["engine"]
        accent = theme["accent"]
        speed = theme["speed"]
        if "access" in theme and theme["access"] not in ACCESS_VALUES:
            raise ValueError(f"Invalid access for {theme['id']}: expected free or pro")
        if theme["id"] == "simplexNoise" and (
            engine != "simplexNoise" or theme.get("access") == "pro"
        ):
            raise ValueError("Simplex Noise must use the simplexNoise engine and be free")
        if (theme["id"] == "dithering" or not isinstance(engine, str) or engine not in THEME_ENGINES
                or (theme.get("texture") is not None and engine not in TEXTURED_ENGINES)
                or ("dark" in theme and not isinstance(theme["dark"], bool))
                or not is_catalog_text(theme["title"])
                or type(accent) is not int or not 0 <= accent <= 0xFFFFFF
                or not is_number(speed) or not 0.1 <= speed <= 4.0):
            raise ValueError(f"Invalid theme metadata for {theme['id']}")
        collect_assets(references, theme, "orb", "texture")
    if "simplexNoise" not in theme_ids:
        raise ValueError("The catalog must include Simplex Noise")

    badge_ids = set()
    for badge in badges:
        require_fields(badge, BADGE_FIELDS, {"outline", "inset", "lockedText", "earnedText"}, "badge")
        require_id(badge, badge_ids)
        rule = badge["rule"]
        target = badge["target"]
        if (rule not in ("sessions", "hours", "streak", "date")
                or type(target) is not int or not 1 <= target <= 1_000_000):
            raise ValueError(f"Invalid badge rule or target for {badge['id']}")
        builtin_rule = BUILTIN_BADGE_RULES.get(badge["id"])
        if builtin_rule is not None and builtin_rule != (rule, target):
            raise ValueError(f"Cannot change the earning rule for {badge['id']}")
        for field in ("title", "caption"):
            if not is_catalog_text(badge[field]):
                raise ValueError(f"Invalid {field} for {badge['id']}")
        inset = badge.get("inset")
        if inset is not None and (not is_number(inset) or not 0 < inset <= 1):
            raise ValueError(f"Invalid inset for {badge['id']}")
        if builtin_rule is not None and rule == "sessions" and inset is None:
            raise ValueError(f"Missing inset for {badge['id']}")
        for field in ("lockedText", "earnedText"):
            text = badge.get(field)
            if (rule == "date" and not is_catalog_text(text)) or (text is not None and not isinstance(text, str)):
                raise ValueError(f"Invalid {field} for {badge['id']}")
        collect_assets(references, badge, "art", "outline")
    missing_badges = BUILTIN_BADGE_RULES.keys() - badge_ids
    if missing_badges:
        raise ValueError("Missing built-in badges: " + ", ".join(sorted(missing_badges)))
    return references


def collect_assets(references, record, required, optional):
    keys = [record[required]]
    if record.get(optional) is not None:
        keys.append(record[optional])
    for key in keys:
        if not isinstance(key, str) or not KEY.fullmatch(key):
            raise ValueError(f"Invalid asset key for {record['id']}: {key!r}")
        references.add(key)


def read_image(source_path):
    if not is_text(source_path):
        raise ValueError("Asset paths must be nonempty strings")
    relative = PurePosixPath(source_path)
    if relative.is_absolute() or ".." in relative.parts or "\\" in source_path or ":" in source_path:
        raise ValueError(f"Expected a repository-relative asset path: {source_path}")
    path = (REPO / relative).resolve(strict=True)
    if REPO not in path.parents or not path.is_file():
        raise ValueError(f"Expected a file inside the repository: {source_path}")
    extension = relative.suffix[1:].lower()
    if extension not in ("png", "webp", "jpg", "jpeg"):
        raise ValueError(f"Unsupported image extension: {source_path}")
    if extension == "jpeg":
        extension = "jpg"
    with path.open("rb") as image:
        data = image.read(MAX_ASSET_BYTES + 1)
    if len(data) > MAX_ASSET_BYTES:
        raise ValueError(f"Image is larger than 4 MiB: {source_path}")
    if not matches_format(data, extension):
        raise ValueError(f"Image data does not match the extension: {source_path}")
    return extension, data


def matches_format(data, extension):
    if extension == "png":
        return (data.startswith(b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR")
                and data.endswith(b"\x00\x00\x00\x00IEND\xaeB`\x82") and len(data) > 45)
    if extension == "webp":
        return (len(data) > 20 and data.startswith(b"RIFF")
                and int.from_bytes(data[4:8], "little") + 8 == len(data)
                and data[8:12] == b"WEBP" and data[12:16] in (b"VP8 ", b"VP8L", b"VP8X"))
    return len(data) > 4 and data.startswith(b"\xff\xd8\xff") and data.endswith(b"\xff\xd9")


def json_bytes(value):
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":"), allow_nan=False).encode("utf-8")


def build(public):
    catalog = json.loads(SOURCE.read_text(encoding="utf-8"), object_pairs_hook=unique_object)
    require_fields(catalog, {"schema", "themes", "badges", "assets"}, {"features", "reviewPrompt", "promoOffer"}, "catalog")
    if type(catalog["schema"]) is not int or catalog["schema"] != 1:
        raise ValueError("Expected catalog schema 1")
    features = catalog.get("features", {})
    if not isinstance(features, dict) or not set(features) <= FEATURE_KEYS:
        raise ValueError("Supported feature keys are " + ", ".join(sorted(FEATURE_KEYS)))
    if any(access not in ACCESS_VALUES for access in features.values()):
        raise ValueError("Feature access must be free or pro")
    if "reviewPrompt" in catalog and catalog["reviewPrompt"] is not None:
        validate_review_prompt(catalog["reviewPrompt"])
    if "promoOffer" in catalog and catalog["promoOffer"] is not None:
        validate_promo_offer(catalog["promoOffer"])
    sources = catalog["assets"]
    if not isinstance(sources, dict) or set(sources) != asset_references(catalog):
        raise ValueError("Asset sources must match the references from themes and badges")

    if public.is_symlink() or (public.exists() and (not public.is_dir() or any(public.iterdir()))):
        raise ValueError(f"Choose a new or empty output directory: {public}")
    public.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=public.parent) as staging:
        site = Path(staging) / "public"
        assets_dir = site / "v1" / "assets"
        assets_dir.mkdir(parents=True)
        catalog["assets"] = {}
        total_bytes = 0
        for key, source_path in sorted(sources.items()):
            extension, data = read_image(source_path)
            total_bytes += len(data)
            if total_bytes > MAX_TOTAL_ASSET_BYTES:
                raise ValueError("Catalog assets exceed 40 MiB")
            digest = hashlib.sha256(data).hexdigest()
            filename = assets_dir / f"{digest}.{extension}"
            if not filename.exists():
                filename.write_bytes(data)
            catalog["assets"][key] = {"sha256": digest, "extension": extension, "bytes": len(data)}

        catalog["revision"] = hashlib.sha256(json_bytes(catalog)).hexdigest()
        manifest = assets_dir.parent / "catalog.json"
        manifest_bytes = json_bytes(catalog) + b"\n"
        if len(manifest_bytes) > MAX_MANIFEST_BYTES:
            raise ValueError("Catalog manifest exceeds 512 KiB")
        manifest.write_bytes(manifest_bytes)
        site.rename(public)
        print(f"Catalog {catalog['revision']}: {len(catalog['themes'])} themes, {len(catalog['badges'])} badges, "
              f"{len(catalog['assets'])} asset keys")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("public", type=Path, help="new or empty directory that will contain v1/")
    args = parser.parse_args()
    try:
        build(args.public)
    except (OSError, ValueError) as error:
        parser.exit(1, f"Catalog build failed: {error}\n")


if __name__ == "__main__":
    main()
