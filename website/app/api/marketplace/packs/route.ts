import { NextResponse } from "next/server";
import { getSupabaseServerClient } from "@/lib/supabase";

export const dynamic = "force-dynamic";

export async function GET() {
  const supabase = getSupabaseServerClient();
  if (!supabase) {
    return NextResponse.json({
      configured: false,
      packs: [],
      environment: {
        hasSupabaseUrl: Boolean(process.env.NEXT_PUBLIC_SUPABASE_URL),
        hasServiceRoleKey: Boolean(process.env.SUPABASE_SERVICE_ROLE_KEY),
      },
    });
  }

  const { data, error } = await supabase
    .from("marketplace_packs")
    .select(
      "slug,name,description,pack_number,price_inr,preview_image,storage_path,google_drive_url,status,likes_count,source,author_name"
    )
    .order("pack_number", { ascending: true });

  if (error) {
    return NextResponse.json(
      { configured: true, packs: [], error: error.message },
      { status: 500 }
    );
  }

  const { data: approvedSubmissions } = await supabase
    .from("marketplace_submissions")
    .select("slug,name,description,preview_image_path,pack_path,status,likes_count,author_name")
    .eq("status", "approved")
    .order("created_at", { ascending: false });

  const communityPacks = await Promise.all(
    (approvedSubmissions ?? []).map(async (submission) => {
      let previewImage: string | null = null;
      if (submission.preview_image_path) {
        const signed = await supabase.storage
          .from("community-packs")
          .createSignedUrl(submission.preview_image_path, 3600);
        previewImage = signed.data?.signedUrl ?? null;
      }
      return {
        slug: submission.slug,
        name: submission.name,
        description: submission.description,
        pack_number: 1000,
        price_inr: 0,
        preview_image: previewImage,
        storage_path: submission.pack_path,
        google_drive_url: null,
        status: "available",
        likes_count: submission.likes_count ?? 0,
        source: "community",
        author_name: submission.author_name,
      };
    })
  );

  return NextResponse.json({
    configured: true,
    packs: [...(data ?? []), ...communityPacks],
  });
}
