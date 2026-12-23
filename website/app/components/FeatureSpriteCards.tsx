"use client";

import { useEffect, useState } from "react";

const FEATURES = [
  {
    code: "01 // AVATARS",
    title: "GF & BF 32-Bit Pixel Sprites",
    detail:
      "Frame-accurate pixel characters with automatic height normalization, soft ground shadows, and cursor-following physics.",
    frames: ["/sprites/idle.png", "/sprites/walk1.png", "/sprites/walk2.png"],
  },
  {
    code: "02 // ON-DEVICE AI",
    title: "ScreenCaptureKit + Vision + Apple Intelligence",
    detail:
      "Reads active screen context locally via ScreenCaptureKit, Vision OCR, and FoundationModels. Zero cloud APIs and zero data leaving your Mac.",
    frames: ["/sprites/idle.png", "/sprites/surprised.png", "/sprites/kiss.png"],
  },
  {
    code: "03 // MODES",
    title: "Active Avatar & Silent Ambient",
    detail:
      "Switch between live thought bubbles and silent expression-only reactions.",
    frames: ["/sprites/sit.png", "/sprites/surprised.png", "/sprites/idle.png"],
  },
  {
    code: "04 // STATES",
    title: "Idle Sit, Music, Dance & Code Hints",
    detail:
      "Sits after idle time and reacts with concise music, dance, logic, or math moments.",
    frames: ["/sprites/sit.png", "/sprites/music.png", "/sprites/dance.png"],
  },
  {
    code: "05 // STUDIO",
    title: "5-Step Setup & <Name>'s Studio",
    detail:
      "Choose your companion, name, reply mode, cloud theme, and optional sprite pack.",
    frames: ["/sprites/bf/idle.png", "/sprites/bf/music.png", "/sprites/bf/dance.png"],
  },
  {
    code: "06 // BOSS KEY",
    title: "Instant ⌘⇧D Hide / Summon",
    detail:
      "Toggle Deskbuddy on or off across your desktop whenever you need a clean screen.",
    frames: ["/sprites/kiss.png", "/sprites/surprised.png", "/sprites/idle.png"],
  },
] as const;

export function FeatureSpriteCards() {
  const [frame, setFrame] = useState(0);

  useEffect(() => {
    const timer = window.setInterval(() => {
      setFrame((current) => (current + 1) % 3);
    }, 650);
    return () => window.clearInterval(timer);
  }, []);

  return (
    <div className="grid gap-6 md:grid-cols-2 lg:grid-cols-3">
      {FEATURES.map((feat, cardIndex) => {
        const frames = feat.frames as readonly string[];
        const sprite =
          frames[(frame + cardIndex) % frames.length] || "/sprites/idle.png";

        return (
          <article
            key={feat.code}
            className="group flex min-h-72 flex-col justify-between overflow-hidden rounded-2xl border-4 border-[#2894a8] bg-white/90 p-5 transition hover:-translate-y-1 hover:shadow-[6px_6px_0_#c7f23a]"
          >
            <div>
              <span className="inline-block rounded bg-[#f49bba] px-2 py-1 font-mono-tech text-[10px] font-bold text-[#0e3a4a]">
                {feat.code}
              </span>
              <h3 className="mt-4 text-lg font-bold text-[#145c6a]">
                {feat.title}
              </h3>
              <p className="mt-2 text-sm leading-relaxed text-[#285f6e]">
                {feat.detail}
              </p>
            </div>
            <div className="relative mt-5 flex h-32 items-end justify-center overflow-hidden rounded-xl border-2 border-dashed border-[#2894a8]/40 bg-[#e8f5f8]">
              <span className="absolute left-3 top-3 h-2 w-2 rounded-full bg-[#f49bba] anim-spark" />
              <img
                src={sprite}
                alt=""
                className="pixel-art h-28 w-28 object-contain transition-transform duration-300 group-hover:-translate-y-1"
              />
            </div>
          </article>
        );
      })}
    </div>
  );
}
