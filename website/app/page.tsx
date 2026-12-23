import Link from "next/link";
import { SiteHeader } from "./components/SiteHeader";
import { HeroTitleWithToggle } from "./components/HeroTitleWithToggle";
import { RandomY2KStickers } from "./components/RandomY2KStickers";

const FEATURES = [
  {
    code: "01 // AVATARS",
    title: "GF & BF 32-Bit Pixel Sprites",
    detail:
      "Frame-accurate pixel characters with automatic height normalization, soft ground shadows, and cursor-following physics.",
  },
  {
    code: "02 // ON-DEVICE AI",
    title: "ScreenCaptureKit + Vision + Apple Intelligence",
    detail:
      "Reads active screen context locally via ScreenCaptureKit, Vision OCR, and FoundationModels. Zero cloud APIs and zero data leaving your Mac.",
  },
  {
    code: "03 // MODES",
    title: "Active Avatar & Silent Ambient",
    detail:
      "Switch between live thought bubbles (or triple-click your buddy) and silent expression-only reactions with 5 or 10-minute ambient check-ins.",
  },
  {
    code: "04 // STATES",
    title: "Idle Sit, Music, Dance & Code Hints",
    detail:
      "Sits after 10 seconds idle, keeps Music & Dance active on toggle, and chimes in with concise logic or math hints when code or equations appear.",
  },
  {
    code: "05 // STUDIO",
    title: "5-Step Setup & <Name>'s Studio",
    detail:
      "Clean Apple-style onboarding for your companion, name, reply mode, cloud theme, and optional sprite pack.",
  },
  {
    code: "06 // BOSS KEY",
    title: "Instant ⌘⇧D Hide / Summon",
    detail:
      "Toggle Deskbuddy on or off across your desktop with a single system-wide shortcut whenever you need a clean screen.",
  },
];

export default function HomePage() {
  return (
    <div className="min-h-screen y2k-bg y2k-grid text-[#0e3a4a]">
      <SiteHeader active="home" />

      {/* First Screen Wrapper: Hero + Bottom Lime/Teal Bar fill initial viewport */}
      <div className="flex min-h-[calc(100vh-68px)] flex-col justify-between">
        <section className="relative mx-auto flex w-full max-w-6xl flex-1 flex-col justify-center px-5 py-6 sm:px-8 text-center">
          <RandomY2KStickers />

          <HeroTitleWithToggle />

          {/* Action Row */}
          <div className="relative z-20 mt-6 flex flex-wrap items-center justify-center gap-3">
            <a
              href="https://github.com/simplylovelydev/deskbuddy/releases/latest"
              className="rounded-xl border-2 border-[#145c6a] bg-[#c7f23a] px-6 py-3 font-pixel text-[10px] text-[#145c6a] transition hover:bg-[#d8ff5c]"
            >
              DOWNLOAD LATEST (.DMG)
            </a>

            <Link
              href="/marketplace"
              className="rounded-xl border-2 border-[#2894a8] bg-white px-5 py-3 font-pixel text-[9px] text-[#2894a8] transition hover:bg-[#f2fbfd]"
            >
              MARKETPLACE →
            </Link>
          </div>
        </section>

        {/* Sits at bottom of first screen until you scroll */}
        <div className="flex flex-wrap items-center justify-between gap-4 border-y-4 border-[#c7f23a] bg-[#2894a8] px-6 py-4 text-white sm:px-10">
          <div className="flex items-center gap-2 font-pixel text-[8px] sm:text-[9px]">
            <span className="text-white text-base">✦</span>
            <span>NATIVE SWIFT &amp; SWIFTUI</span>
          </div>

          <div className="font-pixel text-sm sm:text-xl tracking-widest text-[#c7f23a]">
            MODERN • RETRO
          </div>

          <div className="flex items-center gap-2 font-pixel text-[8px] sm:text-[9px]">
            <span>100% ON-DEVICE AI</span>
            <span className="text-white text-base">✦</span>
          </div>
        </div>
      </div>

      <main className="relative mx-auto max-w-6xl px-5 py-12 sm:px-8">
        <RandomY2KStickers />

        {/* Features Grid */}
        <section id="features" className="relative z-20">
          <div className="mb-8 flex flex-wrap items-end justify-between gap-4">
            <div>
              <span className="rounded bg-[#c7f23a] px-2.5 py-1 font-pixel text-[9px] text-[#145c6a]">
                FEATURES
              </span>
              <h2 className="y2k-title mt-3 font-pixel text-2xl sm:text-3xl">
                BUILT FOR MACOS
              </h2>
            </div>
            <span className="rounded-full border-2 border-[#2894a8] bg-white px-4 py-1 font-mono-tech text-xs font-bold text-[#2894a8]">
              SWIFT • SCREENCAPTUREKIT • VISION • FOUNDATIONMODELS
            </span>
          </div>

          <div className="grid gap-6 md:grid-cols-2 lg:grid-cols-3">
            {FEATURES.map((feat) => (
              <article
                key={feat.code}
                className="flex flex-col justify-between rounded-2xl border-4 border-[#2894a8] bg-white/90 p-5 transition"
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
              </article>
            ))}
          </div>
        </section>

        {/* Quick Install */}
        <section className="relative z-20 mt-14 rounded-2xl border-4 border-[#c7f23a] bg-[#2894a8] p-6 text-white sm:p-10">
          <p className="font-pixel text-[10px] text-[#c7f23a]">QUICK INSTALL</p>
          <h2 className="mt-3 font-pixel text-xl sm:text-2xl text-white">
            SETUP IN 5 STEPS
          </h2>

          <div className="mt-8 grid gap-5 md:grid-cols-3">
            {[
              {
                step: "01",
                title: "Mount DMG & Drag",
                desc: "Download the latest release and drag Deskbuddy.app into Applications.",
              },
              {
                step: "02",
                title: "First Open on macOS",
                desc: "Right-click Deskbuddy.app → Open to launch the Personal Team build.",
              },
              {
                step: "03",
                title: "Choose Your Buddy",
                desc: "Pick your companion, name, reply mode, and cloud theme.",
              },
              {
                step: "04",
                title: "Add a Sprite Pack",
                desc: "Use a built-in sprite set or import an optional custom pack.",
              },
              {
                step: "05",
                title: "Grant Permissions",
                desc: "Choose only the macOS permissions you want Deskbuddy to use.",
              },
            ].map((item) => (
              <div
                key={item.step}
                className="rounded-xl border-2 border-[#c7f23a] bg-white p-5 text-[#145c6a]"
              >
                <span className="inline-block rounded bg-[#c7f23a] px-2 py-0.5 font-pixel text-[9px] text-[#145c6a]">
                  STEP {item.step}
                </span>
                <h3 className="mt-3 font-bold text-[#145c6a]">{item.title}</h3>
                <p className="mt-1.5 text-sm text-[#285f6e]">{item.desc}</p>
              </div>
            ))}
          </div>
        </section>

        {/* Open Source */}
        <section className="relative z-20 mt-14 rounded-2xl border-4 border-[#2894a8] bg-white/90 p-8 text-center sm:p-12">
          <span className="rounded bg-[#f49bba] px-3 py-1 font-pixel text-[9px] text-[#0e3a4a]">
            OPEN SOURCE • MIT LICENSE
          </span>
          <h2 className="y2k-title mt-5 font-pixel text-2xl sm:text-3xl">
            OPEN TO CONTRIBUTORS
          </h2>
          <p className="mx-auto mt-4 max-w-2xl text-sm sm:text-base text-[#285f6e]">
            Contribute directly to the Swift project in{" "}
            <code className="rounded bg-[#e8f5f8] px-2 py-0.5 font-mono-tech text-xs font-bold text-[#145c6a]">
              Deskbuddy/
            </code>
            . Add new sprites, improve Apple Intelligence prompts, or refine
            macOS physics via pull requests on GitHub.
          </p>

          <div className="mt-7 flex flex-wrap justify-center gap-4">
            <a
              href="https://github.com/simplylovelydev/deskbuddy"
              target="_blank"
              rel="noreferrer"
              className="rounded-xl border-2 border-[#145c6a] bg-[#2894a8] px-6 py-3 font-pixel text-[9px] text-[#c7f23a] transition hover:bg-[#1f7b8c]"
            >
              CONTRIBUTE ON GITHUB
            </a>
            <a
              href="https://github.com/simplylovelydev/deskbuddy/blob/main/LICENSE.md"
              target="_blank"
              rel="noreferrer"
              className="rounded-xl border-2 border-[#2894a8] bg-[#f49bba] px-6 py-3 font-pixel text-[9px] text-[#0e3a4a] transition hover:bg-[#f7b1c8]"
            >
              MIT LICENSE
            </a>
          </div>
        </section>
      </main>

      <footer className="mt-10 border-t-4 border-[#c7f23a] bg-[#2894a8] py-5 text-center font-pixel text-[8px] tracking-widest text-white">
        ✦ DESKBUDDY • MACOS PIXEL COMPANION • MIT LICENSE ✦
      </footer>
    </div>
  );
}