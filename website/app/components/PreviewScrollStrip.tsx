"use client";

const PREVIEW_ITEMS = [
  { label: "GF IDLE", src: "/sprites/idle.png" },
  { label: "GF WALK 1", src: "/sprites/walk1.png" },
  { label: "GF WALK 2", src: "/sprites/walk2.png" },
  { label: "GF SIT", src: "/sprites/sit.png" },
  { label: "GF DANCE", src: "/sprites/dance.png" },
  { label: "GF MUSIC", src: "/sprites/music.png" },
  { label: "BF IDLE", src: "/sprites/bf/idle.png" },
  { label: "BF WALK 1", src: "/sprites/bf/walk1.png" },
  { label: "BF SIT", src: "/sprites/bf/sit.png" },
  { label: "BF DANCE", src: "/sprites/bf/dance.png" },
  { label: "BF MUSIC", src: "/sprites/bf/music.png" },
];

export function PreviewScrollStrip() {
  return (
    <div className="mt-8">
      <div className="mb-2 flex items-center justify-between font-pixel text-[8px] text-[#145c6a]">
        <span>SPRITE PREVIEW SCROLL</span>
        <span>SCROLL →</span>
      </div>
      <div className="flex gap-6 overflow-x-auto pb-4 pt-2">
        {PREVIEW_ITEMS.map((item) => (
          <div
            key={item.label}
            className="flex shrink-0 flex-col items-center gap-2 px-2"
          >
            <img
              src={item.src}
              alt={item.label}
              className="pixel-art sprite-clean h-24 w-24 object-contain"
            />
            <span className="font-pixel text-[7px] text-[#145c6a]">
              {item.label}
            </span>
          </div>
        ))}
      </div>
    </div>
  );
}