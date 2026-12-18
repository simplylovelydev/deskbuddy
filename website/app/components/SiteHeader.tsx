import Link from "next/link";

interface SiteHeaderProps {
  active?: "home" | "marketplace" | "support";
}

export function SiteHeader({ active = "home" }: SiteHeaderProps) {
  return (
    <header className="sticky top-0 z-50 border-b-4 border-[#c7f23a] bg-[#2894a8] text-white">
      <div className="mx-auto flex max-w-7xl items-center justify-between gap-4 px-6 py-4 sm:px-8 sm:py-5">
        <Link
          href="/"
          className="inline-flex items-center gap-3 text-white transition hover:text-[#c7f23a]"
        >
          <img
            src="/logo.png"
            alt="Deskbuddy pixel logo"
            className="pixel-art h-7 w-7 sm:h-8 sm:w-8 rounded-md object-contain"
          />
          <span className="font-pixel text-xs sm:text-sm tracking-wider">
            DESKBUDDY
          </span>
        </Link>

        <nav className="flex items-center gap-5 sm:gap-8 font-pixel text-[10px] sm:text-[11px] uppercase tracking-wider">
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
              SOON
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
        </nav>
      </div>
    </header>
  );
}