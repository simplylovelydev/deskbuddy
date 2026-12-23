import { NextRequest, NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

export async function POST(request: NextRequest) {
  const { setupPassword } = await request.json();
  if (typeof setupPassword !== "string" || setupPassword.length < 8) {
    return NextResponse.json({ error: "A valid setup password is required." }, { status: 400 });
  }

  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json({ error: "Supabase service role is not configured." }, { status: 503 });
  }

  const email = "dineshmunagala670@gmail.com";
  const { data: usersResult, error: listError } = await supabase.auth.admin.listUsers();
  if (listError) {
    return NextResponse.json({ error: "Could not inspect admin users." }, { status: 500 });
  }

  const existing = usersResult.users.find(
    (user) => user.email?.toLowerCase() === email
  );

  if (existing) {
    const { error } = await supabase.auth.admin.updateUserById(existing.id, {
      email,
      password: setupPassword,
      email_confirm: true,
    });
    if (error) {
      return NextResponse.json({ error: "Could not update the admin account." }, { status: 500 });
    }
  } else {
    const { error } = await supabase.auth.admin.createUser({
      email,
      password: setupPassword,
      email_confirm: true,
    });
    if (error) {
      return NextResponse.json({ error: "Could not create the admin account." }, { status: 500 });
    }
  }

  return NextResponse.json({ configured: true });
}
