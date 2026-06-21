import { createClient } from "https://esm.sh/@supabase/supabase-js@2"
import { create, getNumericDate } from "https://deno.land/x/djwt@v3.0.2/mod.ts"

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
const APNS_AUTH_KEY = Deno.env.get("APNS_AUTH_KEY")!
const APNS_KEY_ID = Deno.env.get("APNS_KEY_ID")!
const APNS_TEAM_ID = Deno.env.get("APNS_TEAM_ID")!

const BUNDLE_ID = "com.odudu.COP"
const APNS_HOST = Deno.env.get("APNS_ENV") === "production"
  ? "https://api.push.apple.com"
  : "https://api.sandbox.push.apple.com"

async function importP8(p8: string): Promise<CryptoKey> {
  const pem = p8
    .replace(/-----BEGIN PRIVATE KEY-----/g, "")
    .replace(/-----END PRIVATE KEY-----/g, "")
    .replace(/\s/g, "")
  const binary = Uint8Array.from(atob(pem), c => c.charCodeAt(0))
  return crypto.subtle.importKey(
    "pkcs8",
    binary.buffer,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"]
  )
}

async function makeJWT(): Promise<string> {
  const key = await importP8(APNS_AUTH_KEY)
  return create(
    { alg: "ES256", kid: APNS_KEY_ID, typ: "JWT" },
    { iss: APNS_TEAM_ID, iat: getNumericDate(0) },
    key
  )
}

Deno.serve(async (req) => {
  try {
    const body = await req.json().catch(() => ({}))
    const title: string | undefined = body.title
    const message: string | undefined = body.body
    let announcementId: string | undefined = body.announcement_id

    if (!title || !message) {
      return new Response(
        JSON.stringify({ error: "title and body required" }),
        { status: 400, headers: { "content-type": "application/json" } }
      )
    }

    const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY)

    if (!announcementId) {
      const { data, error } = await supabase
        .from("announcements")
        .insert({ title, body: message })
        .select("id")
        .single()
      if (error) throw error
      announcementId = data.id
    }

    const { data: tokens, error: tokensError } = await supabase
      .from("device_tokens")
      .select("apns_token")
    if (tokensError) throw tokensError

    if (!tokens || tokens.length === 0) {
      return new Response(
        JSON.stringify({ announcement_id: announcementId, sent: 0, total: 0 }),
        { headers: { "content-type": "application/json" } }
      )
    }

    const jwt = await makeJWT()
    const payload = JSON.stringify({
      aps: { alert: { title, body: message }, sound: "default" }
    })

    const results = await Promise.allSettled(
      tokens.map(async ({ apns_token }) => {
        const r = await fetch(`${APNS_HOST}/3/device/${apns_token}`, {
          method: "POST",
          headers: {
            authorization: `bearer ${jwt}`,
            "apns-topic": BUNDLE_ID,
            "apns-push-type": "alert",
            "content-type": "application/json"
          },
          body: payload
        })
        return { token: apns_token, status: r.status, body: r.ok ? null : await r.text() }
      })
    )

    const sent = results.filter(
      r => r.status === "fulfilled" && (r.value as { status: number }).status === 200
    ).length

    return new Response(
      JSON.stringify({ announcement_id: announcementId, sent, total: tokens.length }),
      { headers: { "content-type": "application/json" } }
    )
  } catch (e) {
    console.error(e)
    return new Response(
      JSON.stringify({ error: String(e) }),
      { status: 500, headers: { "content-type": "application/json" } }
    )
  }
})
