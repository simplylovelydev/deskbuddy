"use client";

import Link from "next/link";
import { useState } from "react";

export function SupportModal({
  open,
  onClose,
}: {
  open: boolean;
  onClose: () => void;
}) {
  if (!open) return null;

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-[#0e3a4a]/50 p-4 backdrop-blur-[2px]"
      onClick={onClose}
    >
      <div
        className="relative w-full max-w-sm border-2 border-[#145c6a] bg-[#e9a8be] p-6 shadow-[6px_6px_0px_#145c6a]"
        onClick={(e) => e.stopPropagation()}
      >
        <button
          onClick={onClose}
          aria-label="Close"
          className="absolute top-3 right-3 border-2 border-[#145c6a] bg-white px-2 py-0.5 font-pixel text-xs text-[#145c6a] hover:bg-[#c7f23a]"
        >
          X
        </button>

        <p className="font-pixel text-xs text-[#145c6a]">LIKING DESKBUDDY?</p>
        <h3 className="mt-2 font-pixel text-lg text-[#0e3a4a]">
          Send a little love
        </h3>
        <p className="mt-3 font-mono-tech text-sm leading-relaxed text-[#0e3a4a]">
          Deskbuddy is free &amp; open source. Help support future sprites and
          features with a coffee, cake, or your favorite treat.
        </p>

        <div className="mt-5 flex flex-col gap-2.5">
          <Link
            href="/support"
            onClick={onClose}
            className="inline-flex items-center justify-center gap-2 border-2 border-[#145c6a] bg-[#c7f23a] px-4 py-2.5 font-pixel text-xs text-[#145c6a] shadow-[3px_3px_0px_#145c6a] transition-transform hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none"
          >
            <svg
              viewBox="0 0 16 16"
              width={16}
              height={16}
              style={{ width: 16, height: 16 }}
              shapeRendering="crispEdges"
            >
              <rect x="3" y="5" width="8" height="8" fill="#145c6a" />
              <rect x="4" y="6" width="6" height="6" fill="#ffffff" />
              <rect x="4" y="8" width="6" height="4" fill="#6b3e26" />
              <rect x="11" y="6" width="2" height="1" fill="#145c6a" />
              <rect x="12" y="7" width="1" height="3" fill="#145c6a" />
              <rect x="11" y="10" width="2" height="1" fill="#145c6a" />
              <rect x="5" y="2" width="1" height="2" fill="#145c6a" />
              <rect x="8" y="1" width="1" height="3" fill="#145c6a" />
            </svg>
            <span>Choose a treat</span>
          </Link>

          <button
            onClick={onClose}
            className="border-2 border-[#145c6a] bg-white px-4 py-2 font-pixel text-[11px] text-[#145c6a] hover:bg-[#e8f5f8]"
          >
            Maybe later
          </button>
        </div>
      </div>
    </div>
  );
}

export function FloatingTreatButton() {
  const [open, setOpen] = useState(false);

  return (
    <>
      <button
        onClick={() => setOpen(true)}
        aria-label="Buy me a treat"
        className="fixed right-5 bottom-20 z-40 inline-flex items-center gap-2 border-2 border-[#145c6a] bg-[#c7f23a] px-3.5 py-2.5 font-pixel text-[11px] text-[#145c6a] shadow-[4px_4px_0px_#145c6a] transition-transform hover:-translate-x-0.5 hover:-translate-y-0.5 active:translate-x-0.5 active:translate-y-0.5 active:shadow-none"
      >
        <svg
          viewBox="0 0 16 16"
          width={16}
          height={16}
          style={{ width: 16, height: 16 }}
          shapeRendering="crispEdges"
        >
          <rect x="3" y="5" width="8" height="8" fill="#145c6a" />
          <rect x="4" y="6" width="6" height="6" fill="#ffffff" />
          <rect x="4" y="8" width="6" height="4" fill="#6b3e26" />
          <rect x="11" y="6" width="2" height="1" fill="#145c6a" />
          <rect x="12" y="7" width="1" height="3" fill="#145c6a" />
          <rect x="11" y="10" width="2" height="1" fill="#145c6a" />
          <rect x="5" y="2" width="1" height="2" fill="#145c6a" />
          <rect x="8" y="1" width="1" height="3" fill="#145c6a" />
        </svg>
        <span className="hidden sm:inline">Treat</span>
      </button>

      <SupportModal open={open} onClose={() => setOpen(false)} />
    </>
  );
}