import { cookies } from "next/headers";
import { NextResponse } from "next/server";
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
  if (!(await isAdmin())) {
    return NextResponse.json({ error: "Unauthorized." }, { status: 401 });
  }
  const supabase = getSupabaseServerClient();
  if (!supabase) return NextResponse.json({ error: "Supabase is not configured." }, { status: 503 });

  const { data, error } = await supabase
    .from("marketplace_submissions")
    .select("*")
    .order("created_at", { ascending: false });

  if (error) return NextResponse.json({ error: error.message }, { status: 500 });
  return NextResponse.json({ submissions: data ?? [] });
}
