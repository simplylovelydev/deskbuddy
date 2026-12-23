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

export async function PATCH(
  request: NextRequest,
  context: { params: Promise<{ id: string }> }
) {
  if (!(await isAdmin())) {
    return NextResponse.json({ error: "Unauthorized." }, { status: 401 });
  }

  const { id } = await context.params;
  const { status, adminNote, priceInr } = await request.json();
  if (!["approved", "rejected"].includes(status)) {
    return NextResponse.json({ error: "Invalid moderation status." }, { status: 400 });
  }

  const supabase = getSupabaseServerClient();
  if (!supabase) return NextResponse.json({ error: "Supabase is not configured." }, { status: 503 });

  const { data: submission, error: submissionError } = await supabase
    .from("marketplace_submissions")
    .select("*")
    .eq("id", Number(id))
    .single();

  if (submissionError || !submission) {
    return NextResponse.json({ error: "Submission not found." }, { status: 404 });
  }

  const reviewedBy = process.env.ADMIN_EMAIL || "dineshmunagala670@gmail.com";
  const { error: updateError } = await supabase
    .from("marketplace_submissions")
    .update({
      status,
      admin_note: typeof adminNote === "string" ? adminNote.slice(0, 500) : null,
      reviewed_at: new Date().toISOString(),
      reviewed_by: reviewedBy,
    })
    .eq("id", submission.id);

  if (updateError) {
    return NextResponse.json({ error: updateError.message }, { status: 500 });
  }

  if (status === "approved") {
    const { data: maxPack } = await supabase
      .from("marketplace_packs")
      .select("pack_number")
      .order("pack_number", { ascending: false })
      .limit(1)
      .single();

    const { error: packError } = await supabase.from("marketplace_packs").upsert({
      slug: submission.slug,
      name: submission.name,
      description: submission.description,
      pack_number: (maxPack?.pack_number ?? 100) + 1,
      price_inr: typeof priceInr === "number" && priceInr >= 0 ? priceInr : 0,
      preview_image: null,
      storage_path: submission.pack_path,
      google_drive_url: null,
      status: "available",
      likes_count: submission.likes_count ?? 0,
      source: "community",
      author_name: submission.author_name,
      updated_at: new Date().toISOString(),
    }, { onConflict: "slug" });

    if (packError) {
      return NextResponse.json({ error: packError.message }, { status: 500 });
    }
  }

  return NextResponse.json({ updated: true, status });
}
