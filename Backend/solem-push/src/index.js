const TOKEN_PATTERN = /^[0-9a-fA-F]{64,256}$/;

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "content-type": "application/json; charset=utf-8",
      "cache-control": "no-store",
    },
  });
}

function sanitizeString(value, maxLen = 64) {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  if (!trimmed) return null;
  return trimmed.slice(0, maxLen);
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/v1/health") {
      return jsonResponse({ ok: true });
    }

    if (request.method === "POST" && url.pathname === "/v1/devices") {
      let payload;
      try {
        payload = await request.json();
      } catch {
        return jsonResponse({ error: "invalid_json" }, 400);
      }

      const rawToken = typeof payload?.token === "string" ? payload.token.trim().toLowerCase() : "";
      if (!TOKEN_PATTERN.test(rawToken)) {
        return jsonResponse({ error: "invalid_token" }, 400);
      }

      const environment = payload?.environment === "sandbox" ? "sandbox" : "production";
      const locale = sanitizeString(payload?.locale, 32);
      const timezone = sanitizeString(payload?.timezone, 64);
      const appVersion = sanitizeString(payload?.appVersion, 32);
      const osVersion = sanitizeString(payload?.osVersion, 32);
      const isPro = payload?.isPro === true ? 1 : 0;
      const marketingOptIn = payload?.marketingOptIn === true ? 1 : 0;
      const rawSessions = Number(payload?.completedSessions);
      const completedSessions = Number.isFinite(rawSessions) && rawSessions >= 0
        ? Math.min(1000000, Math.floor(rawSessions))
        : 0;
      const now = new Date().toISOString();

      try {
        await env.DB.prepare(
          `INSERT INTO device_tokens (
             token, environment, locale, timezone, app_version, os_version,
             is_pro, completed_sessions, marketing_opt_in, first_seen_at, last_seen_at
           ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?10)
           ON CONFLICT(token) DO UPDATE SET
             environment = excluded.environment,
             locale = excluded.locale,
             timezone = excluded.timezone,
             app_version = excluded.app_version,
             os_version = excluded.os_version,
             is_pro = excluded.is_pro,
             completed_sessions = excluded.completed_sessions,
             marketing_opt_in = excluded.marketing_opt_in,
             last_seen_at = excluded.last_seen_at`
        )
          .bind(rawToken, environment, locale, timezone, appVersion, osVersion, isPro, completedSessions, marketingOptIn, now)
          .run();

        console.log(
          JSON.stringify({
            event: "device_token_registered",
            environment,
            locale,
            timezone,
            appVersion,
            isPro: Boolean(isPro),
            completedSessions,
            marketingOptIn: Boolean(marketingOptIn),
          })
        );
        return jsonResponse({ ok: true });
      } catch (err) {
        console.error(JSON.stringify({ event: "device_token_error", message: String(err) }));
        return jsonResponse({ error: "storage_error" }, 500);
      }
    }

    return jsonResponse({ error: "not_found" }, 404);
  },
};
