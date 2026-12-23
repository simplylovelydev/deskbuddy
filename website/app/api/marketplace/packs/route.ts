import { NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

export const dynamic = "force-dynamic";

export async function GET() {
  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json({ configured: false, packs: [] });
  }

  const { data, error } = await supabase
    .from("marketplace_packs")
    .select(
      "slug,name,description,pack_number,price_inr,preview_image,storage_path,google_drive_url,status"
    )
    .order("pack_number", { ascending: true });

  if (error) {
    return NextResponse.json(
      { configured: true, packs: [], error: error.message },
      { status: 500 }
    );
  }

  return NextResponse.json({ configured: true, packs: data ?? [] });
}
