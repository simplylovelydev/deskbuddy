"use client";

import { useState } from "react";
import { SiteHeader } from "../components/SiteHeader";
import { RazorpayPaymentButton } from "../components/RazorpayPaymentButton";

const RAZORPAY_SUPPORT_URL = "https://razorpay.me/@dineshmunagala";
const DONATION_SHEET_URL =
  process.env.NEXT_PUBLIC_DONATION_SHEET_URL ||
  "https://script.google.com/macros/s/AKfycbxq4y5O6-2mQWeDCVuC9kTUt3cyswBUOPkuuusVa2TuXvdtYXCxSH3mvIWfGVjA75wFYQ/exec";
const TREAT_UNIT_PRICE = 50;

// Flip to true to show the ₹1 test treat by default, or triple-click the footer to toggle it
const DEFAULT_SHOW_TEST_TREAT = false;

const PRESETS = [
  {
    id: "coffee",
    emoji: "☕",
    name: "COFFEE",
    amount: 50,
    description: "A little caffeine for the next pixel-perfect idea.",
    buttonId: "pl_UDRcZsI9Os4YGV",
  },
  {
    id: "chai",
    emoji: "🫖",
    name: "CHAI",
    amount: 75,
    description: "A cozy chai break between feature releases.",
    buttonId: "pl_UDYddmX4wf7nBa",
  },
  {
    id: "cake",
    emoji: "🍰",
    name: "CAKE",
    amount: 100,
    description: "A sweet thank-you for keeping Deskbuddy growing.",
    buttonId: "pl_UDZPJir7WtFGGJ",
  },
  {
    id: "pizza",
    emoji: "🍕",
    name: "PIZZA",
    amount: 250,
    description: "Fuel for a late-night round of fixes and new features.",
    buttonId: "pl_UDYzkjFqvYgeIi",
  },
  {
    id: "biryani",
    emoji: "🍛",
    name: "BIRYANI",
    amount: 350,
    description: "A proper feast for the next big Deskbuddy update.",
    buttonId: "pl_UDZ39pfwsemgmV",
  },
  {
    id: "party",
    emoji: "🎉",
    name: "PIXEL PARTY",
    amount: 500,
    description: "A big boost for more sprites, polish, and new features.",
    buttonId: "pl_UDZ4iFZip5u8hI",
  },
];

// Hidden ₹1 real Razorpay test treat
const TEST_TREAT = {
  id: "test-treat",
  emoji: "🧪",
  name: "TEST TREAT",
  amount: 1,
  description: "Hidden ₹1 live test item to verify Razorpay + Google Sheets.",
  buttonId: "pl_UDZh0WE85jpxi6",
  isTest: true,
};

export default function SupportPage() {
  const [tab, setTab] = useState<"treats" | "menu">("menu");
  const [selectedPreset, setSelectedPreset] = useState<string>("coffee");
  const [supporterName, setSupporterName] = useState("");
  const [message, setMessage] = useState("");
  const [showTestTreat, setShowTestTreat] = useState<boolean>(
    DEFAULT_SHOW_TEST_TREAT
  );
  const [footerClicks, setFooterClicks] = useState(0);

  const visiblePresets = showTestTreat ? [...PRESETS, TEST_TREAT] : PRESETS;
  const activePreset =
    visiblePresets.find((p) => p.id === selectedPreset) || PRESETS[0];

  const menuTreatCount = +(activePreset.amount / TREAT_UNIT_PRICE).toFixed(2);

  function handleFooterSecretClick() {
    const next = footerClicks + 1;
    if (next >= 3) {
      setShowTestTreat((prev) => {
        const updated = !prev;
        if (!updated && selectedPreset === TEST_TREAT.id) {
          setSelectedPreset("coffee");
        }
        return updated;
      });
      setFooterClicks(0);
    } else {
      setFooterClicks(next);
    }
  }

  async function logDonationToSheet() {
    if (!DONATION_SHEET_URL) return;
    try {
      await fetch(DONATION_SHEET_URL, {
        method: "POST",
        mode: "no-cors",
        headers: { "Content-Type": "text/plain;charset=utf-8" },
        body: JSON.stringify({
          name: supporterName.trim() || "Anonymous",
          message: message.trim(),
          treat:
            tab === "menu"
              ? `${activePreset.name} (${menuTreatCount} ${
                  menuTreatCount === 1 ? "treat" : "treats"
                })`
              : "Custom Treats (1 treat = ₹50)",
          amount: tab === "menu" ? activePreset.amount : "",
        }),
      });
    } catch {
      // Keep checkout unblocked if logging fails
    }
  }

  function handlePresetClick(presetId: string) {
    setSelectedPreset(presetId);
    setTab("menu");
  }

  function openRazorpayPopup() {
    logDonationToSheet();

    const width = 420;
    const height = 740;
    const left = Math.max(
      0,
      Math.round(window.screenX + (window.outerWidth - width) / 2)
    );
    const top = Math.max(
      0,
      Math.round(window.screenY + (window.outerHeight - height) / 2)
    );

    const features = `width=${width},height=${height},left=${left},top=${top},menubar=no,toolbar=no,location=yes,status=no,resizable=yes,scrollbars=yes`;
    const popup = window.open(
      RAZORPAY_SUPPORT_URL,
      "razorpay_treat_checkout",
      features
    );

    if (popup) popup.focus();
  }

  return (
    <div className="min-h-screen y2k-bg y2k-grid text-[#0e3a4a]">
      <SiteHeader active="support" />

      <main className="mx-auto max-w-6xl px-5 py-10 sm:px-8">
        {/* Top Banner */}
        <section className="y2k-frame mb-8 rounded-2xl border-4 border-[#2894a8] bg-white/90 p-6 text-center shadow-[6px_6px_0_#c7f23a] sm:p-8">
          <span className="inline-block rounded bg-[#c7f23a] px-3 py-1 font-pixel text-[9px] text-[#145c6a]">
            SUPPORT INDIE PIXELS
          </span>
          <h1 className="y2k-title mt-4 font-pixel text-xl sm:text-3xl">
            BUY DESKBUDDY A TREAT
          </h1>
          <p className="mx-auto mt-3 max-w-2xl font-mono-tech text-sm leading-relaxed text-[#285f6e]">
            Deskbuddy is free and open source. Pick a treat from the menu on the
            left or pay any amount on Razorpay — every ₹{TREAT_UNIT_PRICE} = 1
            treat!
          </p>
        </section>

        {/* Split Layout */}
        <div className="grid items-start gap-8 lg:grid-cols-[1.15fr_0.85fr]">
          {/* LEFT: Presets Grid */}
          <section>
            <div className="mb-4 flex items-center justify-between">
              <div>
                <p className="font-pixel text-[9px] text-[#145c6a]">
                  PICK A PRESET
                </p>
                <h2 className="mt-1 font-pixel text-base text-[#0e3a4a] sm:text-lg">
                  QUICK TREATS
                </h2>
              </div>
              <div className="flex items-center gap-2">
                {showTestTreat && (
                  <button
                    type="button"
                    onClick={() => {
                      setShowTestTreat(false);
                      if (selectedPreset === TEST_TREAT.id) {
                        setSelectedPreset("coffee");
                      }
                    }}
                    className="rounded border-2 border-[#145c6a] bg-white px-2 py-1 font-pixel text-[7px] text-[#145c6a]"
                  >
                    HIDE TEST
                  </button>
                )}
                <span className="rounded border-2 border-[#145c6a] bg-[#f49bba] px-2.5 py-1 font-pixel text-[8px] text-[#0e3a4a]">
                  1 TREAT = ₹{TREAT_UNIT_PRICE}
                </span>
              </div>
            </div>

            <div className="grid gap-4 sm:grid-cols-2">
              {visiblePresets.map((preset) => {
                const isSelected =
                  tab === "menu" && selectedPreset === preset.id;
                const isTest = "isTest" in preset && preset.isTest;
                return (
                  <button
                    key={preset.id}
                    type="button"
                    onClick={() => handlePresetClick(preset.id)}
                    className={`flex flex-col rounded-2xl border-4 p-5 text-left transition ${
                      isSelected
                        ? "border-[#145c6a] bg-[#c7f23a] shadow-[5px_5px_0_#145c6a]"
                        : isTest
                        ? "border-dashed border-[#f49bba] bg-white/95 shadow-[5px_5px_0_#145c6a]"
                        : "border-[#2894a8] bg-white/90 shadow-[5px_5px_0_#c7f23a] hover:-translate-y-0.5 hover:bg-white"
                    }`}
                  >
                    <div className="flex w-full items-center justify-between">
                      <span aria-hidden="true" className="text-3xl">
                        {preset.emoji}
                      </span>
                      <span className="rounded bg-[#f49bba] px-2 py-1 font-pixel text-[8px] text-[#0e3a4a]">
                        ₹{preset.amount}
                      </span>
                    </div>
                    <h3 className="mt-3 font-pixel text-[10px] text-[#145c6a]">
                      {preset.name}
                    </h3>
                    <p className="mt-2 font-mono-tech text-xs leading-relaxed text-[#285f6e]">
                      {preset.description}
                    </p>
                  </button>
                );
              })}
            </div>
          </section>

          {/* RIGHT: Treat Widget */}
          <aside className="rounded-2xl border-4 border-[#145c6a] bg-white/95 p-6 shadow-[6px_6px_0_#c7f23a]">
            {/* Header */}
            <div className="flex items-start gap-3">
              <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-xl border-2 border-[#145c6a] bg-[#f49bba] text-2xl shadow-[2px_2px_0_#145c6a]">
                {tab === "menu" ? activePreset.emoji : "🍬"}
              </div>
              <div>
                <h2 className="font-pixel text-xs leading-snug text-[#0e3a4a] sm:text-sm">
                  Send Dinesh a treat
                </h2>
                <p className="mt-1 font-mono-tech text-xs text-[#285f6e]">
                  1 treat = ₹{TREAT_UNIT_PRICE}
                </p>
              </div>
            </div>

            {/* Tabs: Menu (Default) / Treats */}
            <div className="mt-5 grid grid-cols-2 rounded-xl border-2 border-[#145c6a] bg-[#e8f5f8] p-1">
              <button
                type="button"
                onClick={() => setTab("menu")}
                className={`rounded-lg py-2 font-pixel text-[9px] transition ${
                  tab === "menu"
                    ? "border-2 border-[#145c6a] bg-white text-[#145c6a] shadow-[2px_2px_0_#c7f23a]"
                    : "text-[#285f6e] hover:text-[#145c6a]"
                }`}
              >
                ☕ Menu
              </button>
              <button
                type="button"
                onClick={() => setTab("treats")}
                className={`rounded-lg py-2 font-pixel text-[9px] transition ${
                  tab === "treats"
                    ? "border-2 border-[#145c6a] bg-white text-[#145c6a] shadow-[2px_2px_0_#c7f23a]"
                    : "text-[#285f6e] hover:text-[#145c6a]"
                }`}
              >
                🍬 Treats
              </button>
            </div>

            {/* Active Tab Info */}
            {tab === "menu" ? (
              <div className="mt-5">
                <p className="font-pixel text-[9px] text-[#145c6a]">
                  SELECTED MENU ITEM
                </p>
                <div className="mt-2.5 flex items-center justify-between rounded-xl border-2 border-[#145c6a] bg-[#e8f5f8] px-4 py-3">
                  <div className="flex items-center gap-2.5">
                    <span className="text-2xl">{activePreset.emoji}</span>
                    <div>
                      <p className="font-pixel text-[10px] text-[#0e3a4a]">
                        {activePreset.name}
                      </p>
                      <p className="mt-0.5 font-mono-tech text-[11px] text-[#285f6e]">
                        = {menuTreatCount}{" "}
                        {menuTreatCount === 1 ? "treat" : "treats"}
                      </p>
                    </div>
                  </div>
                  <span className="rounded bg-[#f49bba] px-2.5 py-1 font-pixel text-[9px] text-[#0e3a4a]">
                    ₹{activePreset.amount}
                  </span>
                </div>
              </div>
            ) : (
              <div className="mt-5 rounded-xl border-2 border-[#145c6a] bg-[#e8f5f8] p-4 text-center">
                <p className="font-pixel text-[10px] text-[#145c6a]">
                  1 TREAT = ₹{TREAT_UNIT_PRICE}
                </p>
                <p className="mt-2 font-mono-tech text-xs leading-relaxed text-[#285f6e]">
                  Pay any amount you want on Razorpay — however much you pay
                  automatically counts as treats (₹{TREAT_UNIT_PRICE} each).
                </p>
              </div>
            )}

            {/* Common Optional Name & Message */}
            <div className="mt-5 space-y-3">
              <div>
                <label
                  htmlFor="supporter-name"
                  className="font-pixel text-[9px] text-[#145c6a]"
                >
                  NAME (OPTIONAL)
                </label>
                <input
                  id="supporter-name"
                  type="text"
                  maxLength={50}
                  value={supporterName}
                  onChange={(e) => setSupporterName(e.target.value)}
                  placeholder="Your name or @handle"
                  className="mt-1.5 w-full rounded-xl border-2 border-[#145c6a] bg-white px-3 py-2 font-mono-tech text-xs text-[#0e3a4a] outline-none focus:border-[#2894a8]"
                />
              </div>

              <div>
                <div className="flex items-center justify-between">
                  <label
                    htmlFor="support-message"
                    className="font-pixel text-[9px] text-[#145c6a]"
                  >
                    MESSAGE (OPTIONAL)
                  </label>
                  <span className="font-mono-tech text-[11px] text-[#285f6e]">
                    {message.length}/200
                  </span>
                </div>
                <textarea
                  id="support-message"
                  rows={3}
                  maxLength={200}
                  value={message}
                  onChange={(e) => setMessage(e.target.value)}
                  placeholder="Say something nice to Dinesh..."
                  className="mt-1.5 w-full resize-none rounded-xl border-2 border-[#145c6a] bg-white p-3 font-mono-tech text-xs text-[#0e3a4a] outline-none focus:border-[#2894a8]"
                />
              </div>
            </div>

            {/* Payment CTA */}
            {tab === "menu" && activePreset.buttonId ? (
              <div
                onClick={() => logDonationToSheet()}
                className="mt-5 flex flex-col items-center gap-2 rounded-xl border-2 border-[#145c6a] bg-[#c7f23a] p-4 shadow-[4px_4px_0_#145c6a]"
              >
                <p className="font-pixel text-[9px] text-[#145c6a]">
                  PAY FOR {activePreset.name} (₹{activePreset.amount})
                </p>
                <RazorpayPaymentButton buttonId={activePreset.buttonId} />
              </div>
            ) : (
              <button
                type="button"
                onClick={openRazorpayPopup}
                className="mt-5 inline-flex w-full items-center justify-center rounded-xl border-2 border-[#145c6a] bg-[#c7f23a] px-4 py-3.5 font-pixel text-[10px] text-[#145c6a] shadow-[4px_4px_0_#145c6a] transition hover:-translate-x-0.5 hover:-translate-y-0.5 hover:bg-[#d8ff5c] active:translate-x-0.5 active:translate-y-0.5 active:shadow-none"
              >
                Send a treat on Razorpay ↗
              </button>
            )}

            {/* Footer Trust Info */}
            <div className="mt-4 text-center font-mono-tech text-[11px] text-[#285f6e]">
              <p className="font-bold text-[#0e3a4a]">
                🔒 Secure checkout by Razorpay
              </p>
              <p className="mt-1">UPI · Cards · Netbanking</p>
            </div>
          </aside>
        </div>
      </main>

      {/* Triple-click the footer text to toggle the hidden ₹1 TEST TREAT */}
      <footer
        onClick={handleFooterSecretClick}
        className="mt-10 cursor-pointer select-none border-t-4 border-[#c7f23a] bg-[#2894a8] py-5 text-center font-pixel text-[8px] tracking-widest text-white"
        title="Deskbuddy"
      >
        ✦ THANKS FOR SUPPORTING DESKBUDDY ✦
      </footer>
    </div>
  );
}