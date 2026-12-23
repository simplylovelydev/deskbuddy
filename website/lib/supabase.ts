import { createClient, SupabaseClient } from "@supabase/supabase-js";

export type MarketplacePack = {
  slug: string;
  name: string;
  description: string | null;
  pack_number: number;
  price_inr: number;
  preview_image: string | null;
  storage_path: string | null;
  google_drive_url: string | null;
  status: "available" | "coming_soon";
  likes_count?: number;
  source?: "official" | "community";
  author_name?: string | null;
};

export function getSupabaseServerClient(): SupabaseClient | null {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;

  if (!url || !serviceKey) return null;

  return createClient(url, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}
