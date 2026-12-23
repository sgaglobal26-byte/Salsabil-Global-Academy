import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const allowedOrigins = new Set([
  "https://salsabil-global-academy.vercel.app",
  "https://salsabil-global-academy-sgaglobal26-2083.vercel.app",
  "https://salsabil-global-academy-git-main-sgaglobal26-2083.vercel.app",
  "https://salsabil-global-academy-5d5vtgrw9-sgaglobal26-2083.vercel.app",
]);

function corsHeaders(req: Request) {
  const origin = req.headers.get("Origin");
  return {
    ...(origin && allowedOrigins.has(origin) ? { "Access-Control-Allow-Origin": origin } : {}),
    "Vary": "Origin",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Max-Age": "600",
  };
}

function json(req: Request, body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders(req), "Content-Type": "application/json" },
  });
}

function normalizeBangladeshMobile(value: string) {
  const digits = value.replace(/\\D/g, "");
  if (/^01[3-9]\\d{8}$/.test(digits)) return "88" + digits;
  if (/^8801[3-9]\\d{8}$/.test(digits)) return digits;
  return null;
}

Deno.serve(async (req) => {
  const origin = req.headers.get("Origin");
  if (origin && !allowedOrigins.has(origin)) {
    return json(req, { error: "এই ওয়েবসাইট থেকে অনুরোধ গ্রহণ করা হচ্ছে না।" }, 403);
  }
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders(req) });
  if (req.method !== "POST") return json(req, { error: "শুধু POST অনুরোধ গ্রহণযোগ্য।" }, 405);

  const contentLength = Number(req.headers.get("Content-Length") || "0");
  if (contentLength > 8_192) return json(req, { error: "অনুরোধের তথ্য নির্ধারিত সীমার বেশি।" }, 413);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const apiKey = Deno.env.get("QSMS_API_KEY");
  const apiSecret = Deno.env.get("QSMS_API_SECRET");
  const senderId = Deno.env.get("QSMS_DEFAULT_SENDER_ID");
  const baseUrl = (Deno.env.get("QSMS_BASE_URL") || "https://api.qsms.com.bd/v2").replace(/\\/$/, "");

  if (!supabaseUrl || !anonKey || !serviceKey || !apiKey || !apiSecret || !senderId) {
    return json(req, { error: "SMS সার্ভারের configuration অসম্পূর্ণ। প্রতিষ্ঠানের দায়িত্বপ্রাপ্ত প্রতিনিধি Supabase Secrets যাচাই করবেন।" }, 503);
  }

  const authorization = req.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) return json(req, { error: "Admin লগইন প্রয়োজন।" }, 401);

  const callerClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: callerData, error: callerError } = await callerClient.auth.getUser();
  if (callerError || !callerData.user) return json(req, { error: "Admin session যাচাই করা যায়নি।" }, 401);

  const { data: adminRole, error: roleError } = await callerClient
    .from("user_roles").select("role").eq("user_id", callerData.user.id)
    .eq("role", "admin").maybeSingle();
  if (roleError || !adminRole) return json(req, { error: "শুধু অনুমোদিত Admin SMS পাঠাতে পারবে।" }, 403);

  let input: Record<string, unknown>;
  try { input = await req.json(); } catch { return json(req, { error: "সঠিক JSON তথ্য পাঠানো হয়নি।" }, 400); }

  const recipient = normalizeBangladeshMobile(String(input.recipient || "").trim());
  const message = String(input.message || "").trim();
  const purpose = String(input.purpose || "");
  const recipientVerified = input.recipient_verified === true;

  if (!recipient) return json(req, { error: "বাংলাদেশি বৈধ মোবাইল নম্বর দিন (01XXXXXXXXX)।" }, 400);
  if (!message || message.length > 500) return json(req, { error: "SMS-এর বার্তা ১–৫০০ অক্ষরের মধ্যে হতে হবে।" }, 400);
  if (!["admission", "fee_receipt", "fee_reminder", "notice"].includes(purpose)) {
    return json(req, { error: "SMS-এর উদ্দেশ্য সঠিকভাবে নির্বাচন করুন।" }, 400);
  }
  if (!recipientVerified) {
    return json(req, { error: "পাঠানোর আগে অভিভাবকের নম্বরটি প্রতিষ্ঠানের রেকর্ডে যাচাই করা নিশ্চিত করুন।" }, 400);
  }

  let providerResponse: Response;
  let providerData: Record<string, unknown> = {};
  try {
    providerResponse = await fetch(baseUrl + "/sms/send", {
      method: "POST",
      headers: {
        "X-API-KEY": apiKey,
        "X-API-SECRET": apiSecret,
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: JSON.stringify({
        recipient,
        message,
        sender_id: senderId,
        type: "transactional",
      }),
      signal: AbortSignal.timeout(15_000),
    });
    providerData = await providerResponse.json().catch(() => ({}));
  } catch {
    return json(req, { error: "Qolek সার্ভারে সংযোগ করা যায়নি। কিছুক্ষণ পর আবার চেষ্টা করুন।" }, 502);
  }

  const data = (providerData.data && typeof providerData.data === "object")
    ? providerData.data as Record<string, unknown> : {};
  const providerMessageId = typeof data.message_id === "string" ? data.message_id : null;
  const providerStatus = providerResponse.ok && providerData.status === "success" ? "queued" : "failed";

  const adminClient = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  await adminClient.from("sga_sms_logs").insert({
    recipient,
    purpose,
    provider_message_id: providerMessageId,
    status: providerStatus,
    message_length: message.length,
    error_code: providerStatus === "failed" ? String(providerData.code || providerResponse.status) : null,
    created_by: callerData.user.id,
  });

  if (providerStatus === "failed") {
    return json(req, {
      success: false,
      error: "Qolek SMS গ্রহণ করেনি। API credentials, wallet balance, KYC ও Sender ID অনুমোদন যাচাই করুন।",
      provider_code: providerData.code || providerResponse.status,
    }, providerResponse.status >= 400 && providerResponse.status < 500 ? providerResponse.status : 502);
  }

  return json(req, {
    success: true,
    status: "queued",
    message_id: providerMessageId,
    message: "Qolek SMS গ্রহণ করেছে; এটি Delivered হয়েছে—এমন নিশ্চয়তা নয়।",
  });
});
