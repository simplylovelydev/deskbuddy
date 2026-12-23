import crypto from "node:crypto";
import { NextRequest, NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

export async function POST(request: NextRequest) {
  const { code, slug, email } = await request.json();

  if (
    typeof code !== "string" ||
    code.trim().length < 6 ||
    typeof slug !== "string" ||
    slug.trim().length === 0
  ) {
    return NextResponse.json(
      { error: "Enter a valid unlock code." },
      { status: 400 }
    );
  }

  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json(
      { error: "Marketplace database is not configured." },
      { status: 503 }
    );
  }

  const codeHash = crypto
    .createHash("sha256")
    .update(code.trim().toUpperCase())
    .digest("hex");

  const { data, error } = await supabase.rpc("verify_marketplace_unlock", {
    p_code_hash: codeHash,
    p_pack_slug: slug.trim(),
    p_email: typeof email === "string" ? email.trim().slice(0, 254) : null,
  });

  if (error) {
    return NextResponse.json({ error: "Could not verify unlock code." }, { status: 500 });
  }

  if (!data) {
    return NextResponse.json(
      { error: "This code is invalid or belongs to another pack." },
      { status: 401 }
    );
  }

  return NextResponse.json({ unlocked: true, pack: data });
}
