import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

export async function POST(request: NextRequest) {
  const form = await request.formData();
  const name = String(form.get("name") || "").trim();
  const description = String(form.get("description") || "").trim();
  const authorName = String(form.get("authorName") || "").trim();
  const authorEmail = String(form.get("authorEmail") || "").trim();
  const pack = form.get("pack");
  const preview = form.get("preview");

  if (!name || !pack || !(pack instanceof Blob)) {
    return NextResponse.json({ error: "Pack name and archive are required." }, { status: 400 });
  }

  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json({ error: "Submission storage is not configured." }, { status: 503 });
  }

  const id = crypto.randomBytes(8).toString("hex");
  const slug = `${name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "")}-${id}`;
  const packName = `community-packs/${slug}/pack.zip`;

  const packUpload = await supabase.storage
    .from("community-packs")
    .upload(packName, await pack.arrayBuffer(), {
      contentType: pack.type || "application/zip",
      upsert: false,
    });
  if (packUpload.error) {
    return NextResponse.json({ error: "Could not upload the pack." }, { status: 500 });
  }

  let previewPath: string | null = null;
  if (preview instanceof Blob && preview.size > 0) {
    const previewName = `community-packs/${slug}/preview.png`;
    const previewUpload = await supabase.storage
      .from("community-packs")
      .upload(previewName, await preview.arrayBuffer(), {
        contentType: preview.type || "image/png",
        upsert: false,
      });
    if (!previewUpload.error) previewPath = previewName;
  }

  const { error } = await supabase.from("marketplace_submissions").insert({
    slug,
    name,
    description: description || null,
    author_name: authorName || null,
    author_email: authorEmail || null,
    preview_image_path: previewPath,
    pack_path: packName,
    status: "pending",
  });

  if (error) {
    return NextResponse.json({ error: "Could not save the submission." }, { status: 500 });
  }

  return NextResponse.json({ submitted: true, slug });
}
