import { cookies } from "next/headers";
import { NextRequest, NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

export async function GET() {
  const cookieStore = await cookies();
  const accessToken = cookieStore.get("deskbuddy-admin-access")?.value;
  if (!accessToken) {
    return NextResponse.json({ authenticated: false }, { status: 401 });
  }

  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json({ authenticated: false }, { status: 503 });
  }

  const { data, error } = await supabase.auth.getUser(accessToken);
  const email = data.user?.email;
  const adminEmail = process.env.ADMIN_EMAIL || "dineshmunagala670@gmail.com";
  if (error || !email || email.toLowerCase() !== adminEmail.toLowerCase()) {
    return NextResponse.json({ authenticated: false }, { status: 401 });
  }

  return NextResponse.json({ authenticated: true, email });
}

export async function POST(request: NextRequest) {
  const { email, password } = await request.json();
  if (typeof email !== "string" || typeof password !== "string") {
    return NextResponse.json({ error: "Email and password are required." }, { status: 400 });
  }

  const adminEmail = process.env.ADMIN_EMAIL || "dineshmunagala670@gmail.com";
  if (email.trim().toLowerCase() !== adminEmail.toLowerCase()) {
    return NextResponse.json({ error: "This account is not authorized for administration." }, { status: 403 });
  }

  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json({ error: "Supabase is not configured." }, { status: 503 });
  }

  const { data, error } = await supabase.auth.signInWithPassword({
    email: email.trim(),
    password,
  });

  if (error || !data.session || data.user.email?.toLowerCase() !== adminEmail.toLowerCase()) {
    return NextResponse.json({ error: "Invalid email or password." }, { status: 401 });
  }

  const response = NextResponse.json({ authenticated: true, email: data.user.email });
  response.cookies.set("deskbuddy-admin-access", data.session.access_token, {
    httpOnly: true,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production",
    path: "/",
    maxAge: data.session.expires_in,
  });
  response.cookies.set("deskbuddy-admin-refresh", data.session.refresh_token, {
    httpOnly: true,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production",
    path: "/",
    maxAge: 60 * 60 * 24 * 30,
  });
  return response;
}

