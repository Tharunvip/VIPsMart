// Supabase Auth "Send SMS" hook — MSG91 delivery for VIPsMart.
//
// Supabase (GoTrue) generates the OTP, stores its hash, rate-limits the
// requests and verifies the code the customer submits. This hook ONLY
// delivers the code through MSG91, so India-specific DLT-approved templates
// and routing can be used while keeping all OTP security inside Supabase.
//
// Configure in Supabase Dashboard → Authentication → Providers → Phone:
//   - Enable Phone auth, choose "Custom SMS provider (Send SMS hook)" and
//     set the hook secret + this function's URL.
// Secrets (Dashboard → Edge Functions → Secrets, never in Flutter):
//   AUTH_HOOK_SECRET   - matches the secret configured on the hook
//   MSG91_AUTH_KEY     - MSG91 API authkey
//   MSG91_TEMPLATE_ID  - DLT-approved OTP template id
//   MSG91_SENDER_ID    - DLT-approved sender/header (e.g. VIPSMR)
//   MSG91_OTP_EXPIRY   - optional, seconds (default 300 = 5 minutes)

interface SmsHookPayload {
  user?: {
    id?: string;
    phone?: string;
    email?: string;
  };
  otp?: string;
  type?: string;
}

const MSG91_SEND_URL = "https://control.msg91.com/api/v5/otp";

Deno.serve(async (req) => {
  // Only Supabase Auth may call this hook.
  const secret = Deno.env.get("AUTH_HOOK_SECRET") ?? "";
  const provided = req.headers.get("authorization") ?? "";
  if (!secret || provided !== `Bearer ${secret}`) {
    return new Response(JSON.stringify({ error: "unauthorized" }), {
      status: 401,
      headers: { "Content-Type": "application/json" },
    });
  }

  let payload: SmsHookPayload;
  try {
    payload = await req.json();
  } catch (_) {
    return new Response(JSON.stringify({ error: "invalid_payload" }), {
      status: 400,
      headers: { "Content-Type": "application/json" },
    });
  }

  const phone = payload.user?.phone ?? "";
  const otp = payload.otp ?? "";
  if (!phone || !/^\d{4,8}$/.test(otp)) {
    return new Response(JSON.stringify({ error: "missing_phone_or_otp" }), {
      status: 400,
      headers: { "Content-Type": "application/json" },
    });
  }

  const authKey = Deno.env.get("MSG91_AUTH_KEY") ?? "";
  const templateId = Deno.env.get("MSG91_TEMPLATE_ID") ?? "";
  const senderId = Deno.env.get("MSG91_SENDER_ID") ?? "";
  const otpExpiry = Deno.env.get("MSG91_OTP_EXPIRY") ?? "300";
  if (!authKey || !templateId) {
    console.error("MSG91 secrets are not configured on this project.");
    return new Response(JSON.stringify({ error: "provider_not_configured" }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }

  // MSG91 expects mobile numbers as <country_code><number>, e.g. 919876543210.
  const mobile = phone.replace(/[^\d]/g, "");

  try {
    const response = await fetch(MSG91_SEND_URL, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        authkey: authKey,
      },
      body: JSON.stringify({
        template_id: templateId,
        mobile,
        otp,
        otp_expiry: Number(otpExpiry) || 300,
        // The OTP goes into the DLT template variable, not a sender signature.
        ...(senderId ? { sender: senderId } : {}),
        realTimeResponse: "0",
      }),
    });

    const result = await response.json().catch(() => null);
    // MSG91 returns { type: "success" | "error", ... }.
    if (!response.ok || (result && result.type === "error")) {
      console.error("MSG91 send failed:", response.status, result);
      // Non-2xx makes GoTrue surface a delivery error to the app instead of
      // silently pretending the code was sent.
      return new Response(JSON.stringify({ error: "sms_delivery_failed" }), {
        status: 502,
        headers: { "Content-Type": "application/json" },
      });
    }

    return new Response(JSON.stringify({ success: true }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("MSG91 request error:", error);
    return new Response(JSON.stringify({ error: "sms_delivery_failed" }), {
      status: 502,
      headers: { "Content-Type": "application/json" },
    });
  }
});
