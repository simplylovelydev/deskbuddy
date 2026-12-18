import { SiteHeader } from "../components/SiteHeader";

const TREATS = [
  {
    emoji: "☕",
    name: "COFFEE",
    amount: "₹50",
    paymentUrl: process.env.NEXT_PUBLIC_RAZORPAY_COFFEE_URL,
    description: "A little caffeine for the next pixel-perfect idea.",
  },
  {
    emoji: "🫖",
    name: "CHAI",
    amount: "₹75",
    paymentUrl: process.env.NEXT_PUBLIC_RAZORPAY_CHAI_URL,
    description: "A cozy chai break between feature releases.",
  },
  {
    emoji: "🍰",
    name: "CAKE",
    amount: "₹100",
    paymentUrl: process.env.NEXT_PUBLIC_RAZORPAY_CAKE_URL,
    description: "A sweet thank-you for keeping Deskbuddy growing.",
  },
  {
    emoji: "🍕",
    name: "PIZZA",
    amount: "₹250",
    paymentUrl: process.env.NEXT_PUBLIC_RAZORPAY_PIZZA_URL,
    description: "Fuel for a late-night round of fixes and new features.",
  },
  {
    emoji: "🍛",
    name: "BIRYANI",
    amount: "₹350",
    paymentUrl: process.env.NEXT_PUBLIC_RAZORPAY_BIRYANI_URL,
    description: "A proper feast for the next big Deskbuddy update.",
  },
  {
    emoji: "🎉",
    name: "PIXEL PARTY",
    amount: "₹500",
    paymentUrl: process.env.NEXT_PUBLIC_RAZORPAY_PIXEL_PARTY_URL,
    description: "A big boost for more sprites, polish, and new features.",
  },
];

export default function SupportPage() {
  const allPaymentLinksConfigured = TREATS.every((treat) => treat.paymentUrl);

  return (
    <div className="min-h-screen y2k-bg y2k-grid text-[#0e3a4a]">
      <SiteHeader active="support" />

      <main className="mx-auto max-w-6xl px-5 py-12 sm:px-8">
        <section className="y2k-frame rounded-2xl border-4 border-[#2894a8] bg-white/90 p-7 text-center shadow-[6px_6px_0_#c7f23a] sm:p-12">
          <span className="inline-block rounded bg-[#c7f23a] px-3 py-1 font-pixel text-[9px] text-[#145c6a]">
            SUPPORT INDIE PIXELS
          </span>
          <h1 className="y2k-title mt-5 font-pixel text-2xl sm:text-4xl">
            BUY DESKBUDDY A TREAT
          </h1>
          <p className="mx-auto mt-5 max-w-2xl font-mono-tech text-sm leading-relaxed text-[#285f6e] sm:text-base">
            Deskbuddy is free and open source. If you enjoy having a little
            pixel companion on your Mac, your support helps make more sprites
            and features.
          </p>

          <div className="mx-auto mt-7 max-w-xl rounded-xl border-2 border-[#2894a8] bg-[#e8f5f8] p-4">
            <p className="font-pixel text-[8px] leading-relaxed text-[#145c6a]">
              EACH TREAT OPENS A FIXED-AMOUNT RAZORPAY PAYMENT LINK
            </p>
          </div>
        </section>

        <section className="mt-12">
          <div className="mb-6 text-center">
            <p className="font-pixel text-[9px] text-[#145c6a]">
              PICK YOUR PIXEL POWER-UP
            </p>
            <h2 className="y2k-title mt-3 font-pixel text-xl sm:text-2xl">
              WHAT&apos;S THE TREAT?
            </h2>
          </div>

          <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
            {TREATS.map((treat) => (
              <article
                key={treat.name}
                className="flex flex-col rounded-2xl border-4 border-[#2894a8] bg-white/90 p-5 shadow-[5px_5px_0_#c7f23a]"
              >
                <span
                  aria-hidden="true"
                  className="text-4xl"
                >
                  {treat.emoji}
                </span>
                <div className="mt-4 flex items-center justify-between gap-3">
                  <h3 className="font-pixel text-[10px] text-[#145c6a]">
                    {treat.name}
                  </h3>
                  <span className="rounded bg-[#f49bba] px-2 py-1 font-pixel text-[8px] text-[#0e3a4a]">
                    {treat.amount}
                  </span>
                </div>
                <p className="mt-3 flex-1 font-mono-tech text-sm leading-relaxed text-[#285f6e]">
                  {treat.description}
                </p>
                {treat.paymentUrl ? (
                  <a
                    href={treat.paymentUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="mt-5 inline-flex justify-center rounded-lg border-2 border-[#145c6a] bg-[#c7f23a] px-4 py-3 font-pixel text-[8px] text-[#145c6a] transition hover:bg-[#d8ff5c]"
                  >
                    PAY {treat.amount} ↗
                  </a>
                ) : (
                  <button
                    type="button"
                    disabled
                    title="Add this treat's Razorpay Payment Link to the website environment."
                    className="mt-5 inline-flex cursor-not-allowed justify-center rounded-lg border-2 border-[#145c6a]/40 bg-[#e8f5f8] px-4 py-3 font-pixel text-[8px] text-[#285f6e]/70"
                  >
                    PAYMENT LINK NOT SET
                  </button>
                )}
              </article>
            ))}
          </div>

          {!allPaymentLinksConfigured && (
            <p
              role="status"
              className="mx-auto mt-6 max-w-2xl rounded-lg border-2 border-[#145c6a] bg-[#f49bba] p-4 text-center font-mono-tech text-xs leading-relaxed text-[#0e3a4a]"
            >
              Fixed-price payment links need to be added to the website
              environment before the treat buttons can accept payments.
            </p>
          )}
        </section>
      </main>

      <footer className="mt-10 border-t-4 border-[#c7f23a] bg-[#2894a8] py-5 text-center font-pixel text-[8px] tracking-widest text-white">
        ✦ THANKS FOR SUPPORTING DESKBUDDY ✦
      </footer>
    </div>
  );
}
