import type { Metadata } from "next";
import { Inter, Press_Start_2P, Space_Mono } from "next/font/google";
import { FloatingTreatButton } from "./components/SupportTreat";
import "./globals.css";

export const metadata: Metadata = {
  title: "Deskbuddy — macOS Pixel Companion",
  description: "Y2K macOS pixel companion with on-device AI.",
  icons: {
    icon: "/icon.png",
    shortcut: "/icon.png",
    apple: "/icon.png",
  },
};

const inter = Inter({
  subsets: ["latin"],
  variable: "--font-sans",
});

const pressStart = Press_Start_2P({
  weight: "400",
  subsets: ["latin"],
  variable: "--font-pixel",
});

const spaceMono = Space_Mono({
  weight: ["400", "700"],
  subsets: ["latin"],
  variable: "--font-mono",
});

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html
      lang="en"
      className={`${inter.variable} ${pressStart.variable} ${spaceMono.variable}`}
    >
      <body className="min-h-screen bg-[#050816] font-sans text-[#F4F6FF] antialiased selection:bg-cyan-400/30 selection:text-white">
        {children}
        <FloatingTreatButton />
      </body>
    </html>
  );
}