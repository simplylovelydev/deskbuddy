import crypto from "node:crypto";
import { cookies } from "next/headers";
import { NextRequest, NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

export async function POST(request: NextRequest) {
  const { slug } = await request.json();
  if (typeof slug !== "string" || !slug.trim()) {
    return NextResponse.json({ error: "Pack slug is required." }, { status: 400 });
  }

  const cookieStore = await cookies();
  let voter = cookieStore.get("deskbuddy-voter")?.value;
  if (!voter) voter = crypto.randomBytes(24).toString("hex");

  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json({ error: "Marketplace database is not configured." }, { status: 503 });
  }

  const { data, error } = await supabase.rpc("toggle_marketplace_like", {
    p_pack_slug: slug.trim(),
    p_voter_hash: voter,
  });

  if (error) {
    return NextResponse.json({ error: "Could not update like." }, { status: 500 });
  }

  const result = Array.isArray(data) ? data[0] : data;
  const response = NextResponse.json(result);
  if (!cookieStore.get("deskbuddy-voter")) {
    response.cookies.set("deskbuddy-voter", voter, {
      httpOnly: true,
      sameSite: "lax",
      secure: process.env.NODE_ENV === "production",
      path: "/",
      maxAge: 60 * 60 * 24 * 365,
    });
  }
  return response;
}
