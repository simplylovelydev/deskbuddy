import Link from "next/link";
import { SiteHeader } from "../components/SiteHeader";

const UPCOMING_SKINS = [
  { name: "NOCTURNE RUNNER", pack: "PACK 01", sprite: "/sprites/walk1.png" },
  { name: "SYNTH GROOVE", pack: "PACK 02", sprite: "/sprites/dance.png" },
  { name: "LO-FI DESK LOUNGE", pack: "PACK 03", sprite: "/sprites/sit.png" },
  { name: "ARCADE BOY", pack: "PACK 04", sprite: "/sprites/bf/idle.png" },
  { name: "SOUNDWAVE STUDIO", pack: "PACK 05", sprite: "/sprites/bf/music.png" },
  { name: "COMMUNITY PACKS", pack: "PACK 06", sprite: "/sprites/surprised.png" },
];

export default function MarketplacePage() {
  return (
    <div className="min-h-screen y2k-bg y2k-grid text-[#0e3a4a]">
      <SiteHeader active="marketplace" />

      <main className="mx-auto max-w-6xl px-4 py-12 sm:px-8">
        <div className="y2k-frame rounded-2xl bg-white/80 p-8 text-center sm:p-12">
          <span className="inline-block rounded-full border-2 border-[#2894a8] bg-[#c7f23a] px-4 py-1.5 font-pixel text-[9px] text-[#145c6a]">
            COMING SOON
          </span>
          <h1 className="y2k-title mt-5 font-pixel text-2xl sm:text-5xl">
            MARKETPLACE
          </h1>
          <p className="mx-auto mt-5 max-w-2xl text-sm sm:text-base text-[#285f6e]">
            Custom skin packs are coming soon—we first need to add external skin
            loading to the Swift project in{" "}
            <code className="rounded bg-[#e8f5f8] px-2 py-0.5 font-mono-tech text-xs font-bold text-[#145c6a]">
              Deskbuddy/
            </code>
            .
          </p>
        </div>

        <div className="mt-10 grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
          {UPCOMING_SKINS.map((skin, idx) => (
            <div
              key={skin.name}
              className="rounded-2xl border-4 border-[#2894a8] bg-white/90 p-5 shadow-[6px_6px_0_#c7f23a]"
            >
              <div className="flex items-center justify-between">
                <span className="rounded bg-[#f49bba] px-2 py-0.5 font-mono-tech text-[10px] font-bold text-[#0e3a4a]">
                  {skin.pack}
                </span>
                <span className="rounded bg-[#c7f23a] px-2 py-0.5 font-pixel text-[7px] text-[#145c6a]">
                  COMING SOON
                </span>
              </div>

              <div className="my-6 flex h-28 items-center justify-center rounded-xl border-2 border-dashed border-[#2894a8]/40 bg-[#e8f5f8]">
                <div
                  className={`pixel-sticker rounded-xl p-1.5 ${
                    idx % 2 === 0 ? "-rotate-3" : "rotate-3"
                  }`}
                >
                  <img
                    src={skin.sprite}
                    alt={skin.name}
                    className="pixel-art h-14 w-14 object-contain"
                  />
                </div>
              </div>

              <h2 className="font-pixel text-[11px] text-[#145c6a]">
                {skin.name}
              </h2>
            </div>
          ))}
        </div>

        <div className="mt-12 text-center">
          <Link
            href="/"
            className="inline-block rounded-xl border-2 border-[#2894a8] bg-[#c7f23a] px-6 py-3 font-pixel text-[9px] text-[#145c6a] shadow-[4px_4px_0_#2894a8]"
          >
            ← BACK TO HOME
          </Link>
        </div>
      </main>
    </div>
  );
}