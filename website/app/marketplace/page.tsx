"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { SiteHeader } from "../components/SiteHeader";
import type { MarketplacePack } from "@/lib/supabase";

const FALLBACK_PACKS: MarketplacePack[] = [
  { slug: "nocturne-runner", name: "NOCTURNE RUNNER", description: "A neon-night pixel collection.", pack_number: 1, price_inr: 149, preview_image: "/sprites/walk1.png", storage_path: null, google_drive_url: null, status: "coming_soon" },
  { slug: "synth-groove", name: "SYNTH GROOVE", description: "Music and dance sprites for the night shift.", pack_number: 2, price_inr: 149, preview_image: "/sprites/dance.png", storage_path: null, google_drive_url: null, status: "coming_soon" },
  { slug: "lo-fi-desk-lounge", name: "LO-FI DESK LOUNGE", description: "A calm companion for focused desk sessions.", pack_number: 3, price_inr: 149, preview_image: "/sprites/sit.png", storage_path: null, google_drive_url: null, status: "coming_soon" },
  { slug: "arcade-boy", name: "ARCADE BOY", description: "Retro arcade energy for your BF companion.", pack_number: 4, price_inr: 149, preview_image: "/sprites/bf/idle.png", storage_path: null, google_drive_url: null, status: "coming_soon" },
];

export default function MarketplacePage() {
  const [packs, setPacks] = useState<MarketplacePack[]>(FALLBACK_PACKS);
  const [configured, setConfigured] = useState(true);
  const [selectedPack, setSelectedPack] = useState<MarketplacePack | null>(null);
  const [code, setCode] = useState("");
  const [email, setEmail] = useState("");
  const [message, setMessage] = useState("");
  const [busy, setBusy] = useState(false);
  const [showSubmit, setShowSubmit] = useState(false);
  const [submissionBusy, setSubmissionBusy] = useState(false);
  const [submissionMessage, setSubmissionMessage] = useState("");

  async function toggleLike(slug: string) {
    const response = await fetch("/api/marketplace/like", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ slug }),
    });
    if (!response.ok) return;
    const result = await response.json();
    setPacks((current) =>
      current.map((pack) =>
        pack.slug === slug
          ? { ...pack, likes_count: result.likes_count ?? pack.likes_count }
          : pack
      )
    );
  }

  async function submitPack(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSubmissionBusy(true);
    setSubmissionMessage("");
    const form = event.currentTarget;
    const data = new FormData(form);
    try {
      const response = await fetch("/api/marketplace/submissions", {
        method: "POST",
        body: data,
      });
      const result = await response.json();
      if (!response.ok) {
        setSubmissionMessage(result.error || "Could not submit your pack.");
        return;
      }
      setSubmissionMessage("Submitted successfully. It is waiting for admin approval.");
      form.reset();
    } catch {
      setSubmissionMessage("Could not submit your pack.");
    } finally {
      setSubmissionBusy(false);
    }
  }

  useEffect(() => {
    fetch("/api/marketplace/packs")
      .then((response) => response.json())
      .then((data) => {
        setConfigured(data.configured);
        if (Array.isArray(data.packs) && data.packs.length > 0) {
          setPacks(data.packs);
        }
      })
      .catch(() => setConfigured(false));
  }, []);

  async function unlockPack() {
    if (!selectedPack) return;
    setBusy(true);
    setMessage("");
    try {
      const response = await fetch("/api/marketplace/unlock", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ code, slug: selectedPack.slug, email }),
      });
      const data = await response.json();
      if (!response.ok) {
        setMessage(data.error || "Unable to unlock this pack.");
        return;
      }

      const downloadResponse = await fetch("/api/marketplace/download", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ code, slug: selectedPack.slug }),
      });
      const download = await downloadResponse.json();
      if (downloadResponse.ok && download.url) {
        setMessage("Pack unlocked. Your download is starting.");
        window.open(download.url, "_blank", "noopener,noreferrer");
      } else {
        setMessage("Pack unlocked. Import it in Deskbuddy from Settings → Sprites.");
      }
    } catch {
      setMessage("Unable to verify the unlock code.");
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="min-h-screen y2k-bg y2k-grid text-[#0e3a4a]">
      <SiteHeader active="marketplace" />

      <main className="mx-auto max-w-6xl px-4 py-12 sm:px-8">
        <div className="y2k-frame rounded-2xl bg-white/80 p-8 text-center sm:p-12">
          <span className="inline-block rounded-full border-2 border-[#2894a8] bg-[#c7f23a] px-4 py-1.5 font-pixel text-[9px] text-[#145c6a]">
            SPRITE MARKETPLACE
          </span>
          <h1 className="y2k-title mt-5 font-pixel text-2xl sm:text-5xl">
            MARKETPLACE
          </h1>
          <p className="mx-auto mt-5 max-w-2xl text-sm sm:text-base text-[#285f6e]">
            Unlock custom packs with your purchase code, then import the downloaded folder or zip in Settings → Sprites.
          </p>
          <button
            type="button"
            onClick={() => setShowSubmit(true)}
            className="mt-5 inline-flex items-center justify-center gap-2 rounded-xl border-2 border-[#145c6a] bg-[#f49bba] px-6 py-3 font-pixel text-[9px] text-[#0e3a4a] shadow-[4px_4px_0_#145c6a] transition hover:-translate-y-0.5 hover:bg-[#ffc1d4]"
          >
            <span aria-hidden="true">⬆</span>
            UPLOAD YOUR SPRITE PACK
          </button>
        </div>

        <div className="mt-10 grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
          {packs.map((skin, idx) => (
            <div
              key={skin.name}
              className="rounded-2xl border-4 border-[#2894a8] bg-white/90 p-5 shadow-[6px_6px_0_#c7f23a]"
            >
              <div className="flex items-center justify-between">
                <span className="rounded bg-[#f49bba] px-2 py-0.5 font-mono-tech text-[10px] font-bold text-[#0e3a4a]">
                  PACK {String(skin.pack_number).padStart(2, "0")}
                </span>
                <span className="rounded bg-[#c7f23a] px-2 py-0.5 font-pixel text-[7px] text-[#145c6a]">
                  {skin.status === "available" ? `₹${skin.price_inr}` : "COMING SOON"}
                </span>
              </div>

              <div className="my-6 flex h-28 items-center justify-center rounded-xl border-2 border-dashed border-[#2894a8]/40 bg-[#e8f5f8]">
                <div
                  className={`pixel-sticker rounded-xl p-1.5 ${
                    idx % 2 === 0 ? "-rotate-3" : "rotate-3"
                  }`}
                >
                  <img
                    src={skin.preview_image || "/sprites/surprised.png"}
                    alt={skin.name}
                    className="pixel-art h-14 w-14 object-contain"
                  />
                </div>
              </div>

              <h2 className="font-pixel text-[11px] text-[#145c6a]">
                {skin.name}
              </h2>
              {skin.description && (
                <p className="mt-2 font-mono-tech text-xs text-[#285f6e]">{skin.description}</p>
              )}
              {skin.source === "community" && skin.author_name && (
                <p className="mt-2 font-mono-tech text-[10px] font-bold text-[#2894a8]">
                  BY {skin.author_name.toUpperCase()}
                </p>
              )}
              <button
                type="button"
                onClick={() => toggleLike(skin.slug)}
                className="mt-4 flex w-full items-center justify-center gap-2 rounded-xl border-2 border-[#2894a8] bg-white px-3 py-2 font-pixel text-[8px] text-[#145c6a]"
              >
                ♥ {skin.likes_count ?? 0} LIKE
              </button>
              {skin.status === "available" && (
                <button
                  type="button"
                  onClick={() => {
                    setSelectedPack(skin);
                    setMessage("");
                  }}
                  className="mt-4 w-full rounded-xl border-2 border-[#145c6a] bg-[#c7f23a] px-3 py-2.5 font-pixel text-[8px] text-[#145c6a]"
                >
                  UNLOCK PACK
                </button>
              )}
            </div>
          ))}
        </div>

        {selectedPack && (
          <div className="fixed inset-0 z-[60] flex items-center justify-center bg-[#145c6a]/40 p-4">
            <div className="w-full max-w-md rounded-2xl border-4 border-[#145c6a] bg-white p-6 shadow-[8px_8px_0_#c7f23a]">
              <div className="flex items-center justify-between gap-4">
                <h2 className="font-pixel text-xs text-[#145c6a]">UNLOCK {selectedPack.name}</h2>
                <button type="button" onClick={() => setSelectedPack(null)} className="font-pixel text-xs text-[#145c6a]" aria-label="Close">X</button>
              </div>
              <div className="mt-5 space-y-3">
                <input value={email} onChange={(event) => setEmail(event.target.value)} placeholder="Email (optional)" type="email" className="w-full rounded-xl border-2 border-[#145c6a] px-3 py-2.5 font-mono-tech text-xs" />
                <input value={code} onChange={(event) => setCode(event.target.value)} placeholder="Purchase unlock code" className="w-full rounded-xl border-2 border-[#145c6a] px-3 py-2.5 font-mono-tech text-xs uppercase" />
              </div>
              {message && <p className="mt-3 font-mono-tech text-xs text-[#285f6e]">{message}</p>}
              <button type="button" disabled={busy || !configured} onClick={unlockPack} className="mt-5 w-full rounded-xl border-2 border-[#145c6a] bg-[#c7f23a] px-4 py-3 font-pixel text-[9px] text-[#145c6a] disabled:opacity-50">
                {busy ? "CHECKING..." : "VERIFY & DOWNLOAD"}
              </button>
            </div>
          </div>
        )}

        {showSubmit && (
          <div className="fixed inset-0 z-[60] flex items-center justify-center overflow-y-auto bg-[#145c6a]/40 p-4">
            <form
              onSubmit={submitPack}
              className="w-full max-w-lg rounded-2xl border-4 border-[#145c6a] bg-white p-6 shadow-[8px_8px_0_#c7f23a]"
            >
              <div className="flex items-center justify-between gap-4">
                <h2 className="font-pixel text-xs text-[#145c6a]">SUBMIT A SPRITE PACK</h2>
                <button type="button" onClick={() => setShowSubmit(false)} className="font-pixel text-xs text-[#145c6a]" aria-label="Close">X</button>
              </div>
              <div className="mt-5 space-y-3">
                <input name="name" required maxLength={80} placeholder="Pack name" className="w-full rounded-xl border-2 border-[#145c6a] px-3 py-2.5 font-mono-tech text-xs" />
                <input name="authorName" maxLength={80} placeholder="Creator name (optional)" className="w-full rounded-xl border-2 border-[#145c6a] px-3 py-2.5 font-mono-tech text-xs" />
                <input name="authorEmail" type="email" maxLength={254} placeholder="Creator email (optional)" className="w-full rounded-xl border-2 border-[#145c6a] px-3 py-2.5 font-mono-tech text-xs" />
                <textarea name="description" rows={3} maxLength={500} placeholder="Describe the pack" className="w-full resize-none rounded-xl border-2 border-[#145c6a] p-3 font-mono-tech text-xs" />
                <label className="block font-pixel text-[8px] text-[#145c6a]">
                  SPRITE PACK (.ZIP)
                  <input name="pack" required type="file" accept=".zip" className="mt-2 block w-full font-mono-tech text-xs" />
                </label>
                <label className="block font-pixel text-[8px] text-[#145c6a]">
                  PREVIEW IMAGE (OPTIONAL)
                  <input name="preview" type="file" accept="image/png,image/jpeg,image/webp" className="mt-2 block w-full font-mono-tech text-xs" />
                </label>
              </div>
              {submissionMessage && <p className="mt-3 font-mono-tech text-xs text-[#285f6e]">{submissionMessage}</p>}
              <button type="submit" disabled={submissionBusy} className="mt-5 w-full rounded-xl border-2 border-[#145c6a] bg-[#c7f23a] px-4 py-3 font-pixel text-[9px] text-[#145c6a] disabled:opacity-50">
                {submissionBusy ? "UPLOADING..." : "SUBMIT FOR REVIEW"}
              </button>
            </form>
          </div>
        )}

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