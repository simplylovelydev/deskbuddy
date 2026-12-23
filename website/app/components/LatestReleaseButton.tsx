"use client";

import { useEffect, useState } from "react";

type ReleaseInfo = {
  tagName: string | null;
  downloadUrl: string;
};

export function LatestReleaseButton() {
  const [release, setRelease] = useState<ReleaseInfo>({
    tagName: null,
    downloadUrl:
      "https://github.com/simplylovelydev/deskbuddy/releases/latest",
  });

  useEffect(() => {
    fetch("/api/releases")
      .then((response) => response.json())
      .then((data: ReleaseInfo) => setRelease(data))
      .catch(() => undefined);
  }, []);

  const label = release.tagName
    ? `DOWNLOAD ${release.tagName.toUpperCase()} (.DMG)`
    : "DOWNLOAD LATEST (.DMG)";

  return (
    <a
      href={release.downloadUrl}
      className="rounded-xl border-2 border-[#145c6a] bg-[#c7f23a] px-6 py-3 font-pixel text-[10px] text-[#145c6a] transition hover:bg-[#d8ff5c]"
    >
      {label}
    </a>
  );
}
