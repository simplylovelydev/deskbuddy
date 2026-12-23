"use client";

import Link from "next/link";
import { useState } from "react";

interface SiteHeaderProps {
  active?: "home" | "marketplace" | "support";
}

export function SiteHeader({ active = "home" }: SiteHeaderProps) {
  const [menuOpen, setMenuOpen] = useState(false);

  return (
    <header className="sticky top-0 z-50 border-b-4 border-[#c7f23a] bg-[#2894a8] text-white">
      <div className="mx-auto flex max-w-7xl items-center justify-between gap-4 px-5 py-3.5 sm:px-8 sm:py-5">
        <Link
          href="/"
          onClick={() => setMenuOpen(false)}
          className="inline-flex items-center gap-3 text-white transition hover:text-[#c7f23a]"
        >
          <img
            src="/logo.png"
            alt="Deskbuddy pixel logo"
            className="pixel-art h-7 w-7 rounded-md object-contain sm:h-8 sm:w-8"
          />
          <span className="font-pixel text-xs tracking-wider sm:text-sm">
            DESKBUDDY
          </span>
        </Link>

        {/* Desktop Nav */}
        <nav className="hidden items-center gap-8 font-pixel text-[11px] uppercase tracking-wider sm:flex">
          <Link
            href="/#features"
            className="text-white transition hover:text-[#c7f23a]"
          >
            Features
          </Link>
          <Link
            href="/marketplace"
            className={`inline-flex items-center gap-2 transition ${
              active === "marketplace"
                ? "text-[#c7f23a]"
                : "text-white hover:text-[#c7f23a]"
            }`}
          >
            <span>Marketplace</span>
            <span className="rounded bg-[#c7f23a] px-1.5 py-0.5 font-pixel text-[8px] text-[#145c6a]">
              NEW
            </span>
          </Link>
          <a
            href="https://github.com/simplylovelydev/deskbuddy"
            target="_blank"
            rel="noreferrer"
            className="text-white transition hover:text-[#c7f23a]"
          >
            GitHub
          </a>
          <Link
            href="/support"
            className={`transition ${
              active === "support"
                ? "text-[#c7f23a]"
                : "text-white hover:text-[#c7f23a]"
            }`}
          >
            Support
          </Link>
          <Link
            href="/admin"
            className="rounded border-2 border-[#c7f23a] px-2 py-1 text-[#c7f23a] transition hover:bg-[#c7f23a] hover:text-[#145c6a]"
          >
            Admin
          </Link>
        </nav>

        {/* Mobile Hamburger Button */}
        <button
          type="button"
          onClick={() => setMenuOpen((prev) => !prev)}
          aria-label={menuOpen ? "Close menu" : "Open menu"}
          aria-expanded={menuOpen}
          className="inline-flex h-9 w-9 items-center justify-center border-2 border-[#0e3a4a] bg-[#c7f23a] font-pixel text-xs text-[#145c6a] shadow-[2px_2px_0_#0e3a4a] active:translate-x-0.5 active:translate-y-0.5 active:shadow-none sm:hidden"
        >
          {menuOpen ? "X" : "☰"}
        </button>
      </div>

      {/* Mobile Dropdown Menu */}
      {menuOpen && (
        <nav className="flex flex-col gap-3 border-t-4 border-[#0e3a4a] bg-[#145c6a] px-6 py-4 font-pixel text-[10px] uppercase tracking-wider sm:hidden">
          <Link
            href="/#features"
            onClick={() => setMenuOpen(false)}
            className="py-1 text-white transition hover:text-[#c7f23a]"
          >
            Features
          </Link>
          <Link
            href="/marketplace"
            onClick={() => setMenuOpen(false)}
            className={`inline-flex items-center justify-between py-1 transition ${
              active === "marketplace"
                ? "text-[#c7f23a]"
                : "text-white hover:text-[#c7f23a]"
            }`}
          >
            <span>Marketplace</span>
            <span className="rounded bg-[#c7f23a] px-1.5 py-0.5 font-pixel text-[8px] text-[#145c6a]">
              NEW
            </span>
          </Link>
          <a
            href="https://github.com/simplylovelydev/deskbuddy"
            target="_blank"
            rel="noreferrer"
            onClick={() => setMenuOpen(false)}
            className="py-1 text-white transition hover:text-[#c7f23a]"
          >
            GitHub
          </a>
          <Link
            href="/support"
            onClick={() => setMenuOpen(false)}
            className={`py-1 transition ${
              active === "support"
                ? "text-[#c7f23a]"
                : "text-white hover:text-[#c7f23a]"
            }`}
          >
            Support
          </Link>
          <Link
            href="/admin"
            onClick={() => setMenuOpen(false)}
            className="py-1 text-[#c7f23a]"
          >
            Admin
          </Link>
        </nav>
      )}
    </header>
  );
}