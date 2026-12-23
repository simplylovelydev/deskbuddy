import { NextResponse } from "next/server";

export const revalidate = 300;

export async function GET() {
  try {
    const response = await fetch(
      "https://api.github.com/repos/simplylovelydev/deskbuddy/releases/latest",
      {
        headers: {
          Accept: "application/vnd.github+json",
          "X-GitHub-Api-Version": "2022-11-28",
        },
        next: { revalidate: 300 },
      }
    );

    if (!response.ok) {
      return NextResponse.json(
        {
          tagName: null,
          downloadUrl:
            "https://github.com/simplylovelydev/deskbuddy/releases/latest",
        },
        { status: 200 }
      );
    }

    const release = await response.json();
    const dmgAsset = Array.isArray(release.assets)
      ? release.assets.find(
          (asset: { name?: string }) =>
            typeof asset.name === "string" && asset.name.toLowerCase().endsWith(".dmg")
        )
      : null;

    return NextResponse.json({
      tagName: release.tag_name ?? null,
      downloadUrl:
        dmgAsset?.browser_download_url ??
        "https://github.com/simplylovelydev/deskbuddy/releases/latest",
    });
  } catch {
    return NextResponse.json({
      tagName: null,
      downloadUrl:
        "https://github.com/simplylovelydev/deskbuddy/releases/latest",
    });
  }
}
