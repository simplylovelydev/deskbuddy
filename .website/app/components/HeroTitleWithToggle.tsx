"use client";

import { useEffect, useState } from "react";

type Companion = "gf" | "bf";

const ANIM_FRAMES = ["idle.png", "walk1.png", "idle.png", "walk2.png"] as const;

export function HeroTitleWithToggle() {
  const [selected, setSelected] = useState<Companion>("gf");
  const [frameIndex, setFrameIndex] = useState(0);

  useEffect(() => {
    const timer = window.setInterval(() => {
      setFrameIndex((prev) => (prev + 1) % ANIM_FRAMES.length);
    }, 320);
    return () => window.clearInterval(timer);
  }, []);

  const isGirl = selected === "gf";
  const baseDir = isGirl ? "/sprites" : "/sprites/bf";
  const previewSprite = `${baseDir}/${ANIM_FRAMES[frameIndex]}`;
  const previewLabel = isGirl ? "GF COMPANION" : "BF COMPANION";

  return (
    <div className="flex flex-col items-center">
      <div className="relative mx-auto w-full max-w-4xl py-2">
        {/* Bigger Girl Sprite ONLY: bottom-left, UNDER the text (z-0), tilted & gently swaying */}
        <img
          src="/sprites/idle.png"
          alt="GF companion sprite"
          className="pointer-events-none pixel-art sprite-clean anim-tilt-left absolute -bottom-16 left-0 sm:left-6 z-0 h-48 w-48 sm:h-60 sm:w-60 object-contain"
        />

        {/* Title Layer (z-10) */}
        <div className="relative z-10">
          <p className="font-pixel text-base sm:text-2xl tracking-[0.22em] text-white drop-shadow-[0_3px_0_#2894a8]">
            INTRODUCING
          </p>

          <h1 className="y2k-title mt-3 font-pixel text-4xl sm:text-6xl md:text-7xl tracking-tight leading-none">
            DESKBUDDY
          </h1>

          <div className="mx-auto mt-5 inline-flex max-w-full items-center justify-center rounded-[999px] y2k-oval px-8 py-3 sm:px-14 sm:py-3.5">
            <span className="font-pixel text-[10px] sm:text-sm tracking-wider text-[#d9ff4d] drop-shadow-[0_2px_0_#1e7687]">
              MACOS PIXEL COMPANION
            </span>
          </div>
        </div>

        {/* Boy Sprite: top-right, OVER the text (z-20), tilted & gently swaying */}
        <img
          src="/sprites/bf/music.png"
          alt="BF companion sprite"
          className="pointer-events-none pixel-art sprite-clean anim-tilt-right absolute -top-8 right-2 sm:right-10 z-20 h-32 w-32 sm:h-36 sm:w-36 object-contain"
        />
      </div>

      {/* GF / BF Toggle */}
      <div className="relative z-20 mt-14 flex items-center gap-1 rounded-full border-2 border-[#2894a8] bg-white p-1">
        {(["gf", "bf"] as const).map((mode) => (
          <button
            key={mode}
            type="button"
            onClick={() => {
              setSelected(mode);
              setFrameIndex(0);
            }}
            className={`rounded-full px-5 py-2 font-pixel text-[9px] uppercase transition ${
              selected === mode
                ? "bg-[#2894a8] text-[#c7f23a]"
                : "text-[#2894a8] hover:bg-[#e8f5f8]"
            }`}
          >
            {mode === "gf" ? "GF SPRITE" : "BF SPRITE"}
          </button>
        ))}
      </div>

      {/* Animated Dedicated Preview */}
      <div className="relative z-20 mt-4 flex flex-col items-center">
        <img
          src={previewSprite}
          alt={previewLabel}
          className={`pixel-art sprite-clean object-contain ${
            isGirl ? "h-36 w-36 sm:h-44 sm:w-44" : "h-28 w-28 sm:h-32 sm:w-32"
          }`}
        />
        <span className="mt-1 font-pixel text-[8px] text-[#145c6a]">
          {previewLabel}
        </span>
      </div>
    </div>
  );
}