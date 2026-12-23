import { cookies } from "next/headers";
import { NextRequest, NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

async function isAdmin() {
  const cookieStore = await cookies();
  const accessToken = cookieStore.get("deskbuddy-admin-access")?.value;
  if (!accessToken) return false;
  const supabase = getSupabaseServerClient();
  if (!supabase) return false;
  const { data, error } = await supabase.auth.getUser(accessToken);
  const adminEmail = process.env.ADMIN_EMAIL || "dineshmunagala670@gmail.com";
  return !error && data.user?.email?.toLowerCase() === adminEmail.toLowerCase();
}

export async function GET() {
  if (!(await isAdmin())) return NextResponse.json({ error: "Unauthorized." }, { status: 401 });
  const supabase = getSupabaseServerClient();
  if (!supabase) return NextResponse.json({ error: "Supabase is not configured." }, { status: 503 });
  const { data, error } = await supabase
    .from("marketplace_packs")
    .select("*")
    .order("pack_number", { ascending: true });
  if (error) return NextResponse.json({ error: error.message }, { status: 500 });
  return NextResponse.json({ packs: data ?? [] });
}

export async function POST(request: NextRequest) {
  if (!(await isAdmin())) return NextResponse.json({ error: "Unauthorized." }, { status: 401 });
  const body = await request.json();
  const supabase = getSupabaseServerClient();
  if (!supabase) return NextResponse.json({ error: "Supabase is not configured." }, { status: 503 });
  const slug = String(body.slug || "").trim().toLowerCase().replace(/[^a-z0-9]+/g, "-");
  if (!slug || !body.name) return NextResponse.json({ error: "Name and slug are required." }, { status: 400 });

  const { error } = await supabase.from("marketplace_packs").upsert({
    slug,
    name: body.name,
    description: body.description || null,
    pack_number: Number(body.packNumber) || 1,
    price_inr: Number(body.priceInr) || 0,
    preview_image: body.previewImage || null,
    storage_path: body.storagePath || null,
    google_drive_url: body.googleDriveUrl || null,
    status: body.status || "coming_soon",
    source: body.source || "official",
    author_name: body.authorName || null,
  }, { onConflict: "slug" });
  if (error) return NextResponse.json({ error: error.message }, { status: 500 });
  return NextResponse.json({ saved: true });
}
