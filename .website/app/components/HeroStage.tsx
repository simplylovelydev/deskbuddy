"use client";

import { useEffect, useState } from "react";

type Companion = "gf" | "bf";
type Pose = "idle" | "walk" | "sit" | "dance" | "music" | "kiss" | "surprised";

const POSES: { id: Pose; label: string }[] = [
  { id: "idle", label: "IDLE" },
  { id: "walk", label: "WALK" },
  { id: "sit", label: "SIT" },
  { id: "dance", label: "DANCE" },
  { id: "music", label: "MUSIC" },
  { id: "surprised", label: "ALERT" },
  { id: "kiss", label: "GG" },
];

export function HeroStage() {
  const [companion, setCompanion] = useState<Companion>("bf");
  const [pose, setPose] = useState<Pose>("idle");
  const [walkStep, setWalkStep] = useState<0 | 1>(0);

  useEffect(() => {
    if (pose !== "walk") return;
    const timer = window.setInterval(() => {
      setWalkStep((prev) => (prev === 0 ? 1 : 0));
    }, 240);
    return () => window.clearInterval(timer);
  }, [pose]);

  const basePath = companion === "gf" ? "/sprites" : "/sprites/bf";
  const activeSprite =
    pose === "walk"
      ? `${basePath}/walk${walkStep === 0 ? "1" : "2"}.png`
      : `${basePath}/${pose}.png`;

  return (
    <div className="flex flex-col items-center gap-3">
      {/* GF / BF Toggle */}
      <div className="flex items-center gap-1 rounded-full border-2 border-[#2894a8] bg-white p-1">
        {(["gf", "bf"] as const).map((mode) => (
          <button
            key={mode}
            type="button"
            onClick={() => setCompanion(mode)}
            className={`rounded-full px-4 py-1.5 font-pixel text-[9px] uppercase transition ${
              companion === mode
                ? "bg-[#2894a8] text-[#c7f23a]"
                : "text-[#2894a8] hover:bg-[#e8f5f8]"
            }`}
          >
            {mode === "gf" ? "GF SPRITE" : "BF SPRITE"}
          </button>
        ))}
      </div>

      {/* Pose Buttons */}
      <div className="flex flex-wrap justify-center gap-1.5">
        {POSES.map((item) => (
          <button
            key={item.id}
            type="button"
            onClick={() => setPose(item.id)}
            className={`rounded-lg border-2 px-2.5 py-1.5 font-pixel text-[8px] transition ${
              pose === item.id
                ? "border-[#2894a8] bg-[#c7f23a] text-[#145c6a]"
                : "border-[#2894a8] bg-white text-[#1f7b8c] hover:bg-[#e8f5f8]"
            }`}
          >
            {item.label}
          </button>
        ))}
      </div>

      {/* Active Pose Badge */}
      <span className="font-pixel text-[8px] text-[#145c6a]">
        ACTIVE: {companion.toUpperCase()}::{pose.toUpperCase()} (
        <button
          type="button"
          onClick={() =>
            setPose((current) => (current === "idle" ? "dance" : "idle"))
          }
          className="underline hover:text-[#2894a8]"
        >
          {activeSprite.split("/").pop()}
        </button>
        )
      </span>
    </div>
  );
}