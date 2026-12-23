import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

function googleDriveDirectUrl(url: string): string {
  try {
    const parsed = new URL(url);
    if (!parsed.hostname.includes("drive.google.com")) return url;

    const idFromQuery = parsed.searchParams.get("id");
    const fileMatch = parsed.pathname.match(/\/file\/d\/([^/]+)/);
    const id = idFromQuery || fileMatch?.[1];

    return id
      ? `https://drive.google.com/uc?export=download&id=${encodeURIComponent(id)}`
      : url;
  } catch {
    return url;
  }
}

export async function POST(request: NextRequest) {
  const { code, slug } = await request.json();
  if (typeof code !== "string" || typeof slug !== "string") {
    return NextResponse.json({ error: "Invalid unlock request." }, { status: 400 });
  }

  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json({ error: "Marketplace database is not configured." }, { status: 503 });
  }

  const codeHash = crypto
    .createHash("sha256")
    .update(code.trim().toUpperCase())
    .digest("hex");

  const { data: verified, error: verifyError } = await supabase.rpc(
    "verify_marketplace_unlock",
    {
      p_code_hash: codeHash,
      p_pack_slug: slug.trim(),
      p_email: null,
    }
  );

  if (verifyError || !verified) {
    return NextResponse.json({ error: "Unlock required." }, { status: 401 });
  }

  const { data: pack, error: packError } = await supabase
    .from("marketplace_packs")
    .select("storage_path,google_drive_url")
    .eq("slug", slug.trim())
    .single();

  if (packError || !pack) {
    return NextResponse.json({ error: "Pack not found." }, { status: 404 });
  }

  if (pack.storage_path) {
    const buckets = pack.storage_path.startsWith("community-packs/")
      ? ["community-packs", "sprite-packs"]
      : ["sprite-packs", "community-packs"];
    for (const bucket of buckets) {
      const { data, error } = await supabase.storage
        .from(bucket)
        .createSignedUrl(pack.storage_path, 3600);

      if (!error && data?.signedUrl) {
        return NextResponse.json({ url: data.signedUrl, source: "supabase" });
      }
    }
  }

  if (pack.google_drive_url) {
    return NextResponse.json({
      url: googleDriveDirectUrl(pack.google_drive_url),
      source: "google_drive",
    });
  }

  return NextResponse.json({ error: "No download is available for this pack." }, { status: 404 });
}
