import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json"
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers: corsHeaders });
  }

  const authHeader = req.headers.get("Authorization") || "";
  const token = authHeader.replace(/^Bearer\s+/i, "").trim();
  if (!token) {
    return new Response(JSON.stringify({ error: "Please sign in with your free Dark Case membership." }), { status: 401, headers: corsHeaders });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return new Response(JSON.stringify({ error: "Streaming service is not configured." }), { status: 500, headers: corsHeaders });
  }

  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false }
  });
  const { data: userData, error: userError } = await authClient.auth.getUser(token);
  if (userError || !userData?.user) {
    return new Response(JSON.stringify({ error: "Your sign-in has expired. Please sign in again." }), { status: 401, headers: corsHeaders });
  }

  // Only explicitly approved Dark On Demand titles can be streamed.
  const body = await req.json().catch(() => ({}));
  const allowedTitles: Record<string, string | { bucket: string; file: string }> = {
    "Russell Brand: The Fall From Fame": "Russell Brand - The Fall From Fame.mp3",
    "Sir David Jason and the Online Accusations": "Sir David Jason and the Online Accusations.mp3",
    "FOUR LIVES: The Stephen Port Murders": "FOUR LIVES - THE STEPHEN PORT MURDERS.mp3",
    "Zara Aleena: The Failures Before the Crime": "Zara Aleena.mp3",
    "Consumed by Fire — The Human Combustion Mystery": "Consumed by Fire .mp3",
    "The Forensic Files - BTK - Elizabeth Short -  Jack Unterweger - John Wayne Gacy - Jeffrey Dahmer": "The Forensic Files - BTK - Elizabeth Short -  Jack Unterweger - John Wayne Gacy - Jeffrey Dahmer.mp3",
    "Cold Case - DB Cooper - Jill Dando": "Cold Case - DB Cooper - Jill Dando.mp3",
    "The Paranormal Evidence Room": "The Paranormal Evidence Room.mp3",
    "Paranormal Investigator's Workshop": "Paranormal Investigator's Workshop.mp3",
    "The Paranormal Investigators Toolkit": "The Paranormal Investigators Toolkit.mp3",
    "The Dragon Family — Pilot Episode": { bucket: "audiobook-samples", file: "Dragon Family Pilot Episode (FULL).mp3" },
    "Dark Case Cryptozoology": "Dark Case Cryptozoology.mp3",
    "UFO Files": "UFO Files 001.mp3",
    "Not So Merry Christmas 2026": "Not so Merry Christmas 2026.mp3"
  };
  const selected = typeof body?.title === "string" ? allowedTitles[body.title] : undefined;
  const bucketName = typeof selected === "string" ? "dark-on-demand" : selected?.bucket;
  const objectName = typeof selected === "string" ? selected : selected?.file;
  if (!objectName) {
    return new Response(JSON.stringify({ error: "This title is not currently available on Dark On Demand." }), { status: 404, headers: corsHeaders });
  }

  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false }
  });
  const { data, error } = await admin.storage
    .from(bucketName || "dark-on-demand")
    .createSignedUrl(objectName, 21600, { download: false });

  if (error || !data?.signedUrl) {
    return new Response(JSON.stringify({ error: "Unable to prepare the audiobook stream. Please try again." }), { status: 500, headers: corsHeaders });
  }

  return new Response(JSON.stringify({
    title: body.title,
    streamUrl: data.signedUrl,
    expiresIn: 21600
  }), { status: 200, headers: corsHeaders });
});