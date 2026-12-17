import type { Metadata } from "next";
import { Inter, Press_Start_2P, Space_Mono } from "next/font/google";
import "./globals.css";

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

export const metadata: Metadata = {
  title: "DESKBUDDY — Native macOS Pixel Companion",
  description:
    "Lightweight native macOS desktop companion built with Swift, SwiftUI, ScreenCaptureKit, Vision OCR, and on-device Apple Intelligence.",
};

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
      </body>
    </html>
  );
}