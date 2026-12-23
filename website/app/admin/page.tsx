"use client";

import { useEffect, useState } from "react";
import { SiteHeader } from "../components/SiteHeader";

type Submission = {
  id: number;
  slug: string;
  name: string;
  description: string | null;
  author_name: string | null;
  author_email: string | null;
  status: "pending" | "approved" | "rejected";
  admin_note: string | null;
  likes_count: number;
  created_at: string;
};

type Pack = {
  id: number;
  slug: string;
  name: string;
  status: "available" | "coming_soon";
  price_inr: number;
  likes_count: number;
  source: "official" | "community";
};

export default function AdminPage() {
  const [authenticated, setAuthenticated] = useState(false);
  const [checking, setChecking] = useState(true);
  const [email, setEmail] = useState("dineshmunagala670@gmail.com");
  const [password, setPassword] = useState("");
  const [message, setMessage] = useState("");
  const [submissions, setSubmissions] = useState<Submission[]>([]);
  const [packs, setPacks] = useState<Pack[]>([]);
  const [tab, setTab] = useState<"submissions" | "packs">("submissions");

  async function loadAdminData() {
    const [submissionsResponse, packsResponse] = await Promise.all([
      fetch("/api/admin/submissions"),
      fetch("/api/admin/packs"),
    ]);
    if (submissionsResponse.ok) {
      setSubmissions((await submissionsResponse.json()).submissions ?? []);
    }
    if (packsResponse.ok) {
      setPacks((await packsResponse.json()).packs ?? []);
    }
  }

  useEffect(() => {
    fetch("/api/admin/session")
      .then((response) => {
        setAuthenticated(response.ok);
        if (response.ok) loadAdminData();
      })
      .finally(() => setChecking(false));
  }, []);

  async function login(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setMessage("");
    const response = await fetch("/api/admin/session", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ email, password }),
    });
    const data = await response.json();
    if (!response.ok) {
      setMessage(data.error || "Login failed.");
      return;
    }
    setAuthenticated(true);
    setPassword("");
    loadAdminData();
  }

  async function moderate(id: number, status: "approved" | "rejected") {
    const note = window.prompt(
      status === "approved"
        ? "Optional approval note"
        : "Reason for rejection",
      ""
    );
    const price = status === "approved"
      ? Number(window.prompt("Pack price in INR", "149") || "0")
      : 0;
    const response = await fetch(`/api/admin/submissions/${id}`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ status, adminNote: note, priceInr: price }),
    });
    if (response.ok) loadAdminData();
  }

  async function logout() {
    await fetch("/api/admin/logout", { method: "POST" });
    setAuthenticated(false);
  }

  if (checking) {
    return <div className="min-h-screen y2k-bg y2k-grid" />;
  }

  return (
    <div className="min-h-screen y2k-bg y2k-grid text-[#0e3a4a]">
      <SiteHeader active="marketplace" />
      <main className="mx-auto max-w-6xl px-5 py-10 sm:px-8">
        {!authenticated ? (
          <form onSubmit={login} className="mx-auto max-w-md rounded-2xl border-4 border-[#145c6a] bg-white p-6 shadow-[8px_8px_0_#c7f23a]">
            <p className="font-pixel text-[9px] text-[#2894a8]">DESKBUDDY ADMIN</p>
            <h1 className="mt-3 font-pixel text-xl text-[#145c6a]">MARKETPLACE LOGIN</h1>
            <div className="mt-4 rounded-xl border-2 border-[#2894a8] bg-[#e8f5f8] px-3 py-2.5 font-mono-tech text-xs text-[#145c6a]">
              Admin email: dineshmunagala670@gmail.com
            </div>
            <input value={email} onChange={(event) => setEmail(event.target.value)} type="email" required placeholder="Admin email" className="mt-5 w-full rounded-xl border-2 border-[#145c6a] px-3 py-3 font-mono-tech text-xs" />
            <input value={password} onChange={(event) => setPassword(event.target.value)} type="password" required placeholder="Password" className="mt-3 w-full rounded-xl border-2 border-[#145c6a] px-3 py-3 font-mono-tech text-xs" />
            {message && <p className="mt-3 font-mono-tech text-xs text-red-700">{message}</p>}
            <button type="submit" className="mt-5 w-full rounded-xl border-2 border-[#145c6a] bg-[#c7f23a] px-4 py-3 font-pixel text-[9px] text-[#145c6a]">SIGN IN</button>
          </form>
        ) : (
          <>
            <div className="flex flex-wrap items-center justify-between gap-4">
              <div>
                <p className="font-pixel text-[9px] text-[#2894a8]">MODERATION CENTER</p>
                <h1 className="mt-2 font-pixel text-xl sm:text-3xl text-[#145c6a]">MARKETPLACE ADMIN</h1>
              </div>
              <button type="button" onClick={logout} className="rounded-xl border-2 border-[#145c6a] bg-white px-4 py-2 font-pixel text-[8px] text-[#145c6a]">LOG OUT</button>
            </div>
            <div className="mt-6 flex gap-3">
              <button type="button" onClick={() => setTab("submissions")} className={`rounded-xl border-2 border-[#145c6a] px-4 py-2 font-pixel text-[8px] ${tab === "submissions" ? "bg-[#c7f23a]" : "bg-white"}`}>SUBMISSIONS</button>
              <button type="button" onClick={() => setTab("packs")} className={`rounded-xl border-2 border-[#145c6a] px-4 py-2 font-pixel text-[8px] ${tab === "packs" ? "bg-[#c7f23a]" : "bg-white"}`}>PACKS</button>
            </div>
            {tab === "submissions" ? (
              <section className="mt-6 grid gap-4">
                {submissions.map((submission) => (
                  <article key={submission.id} className="rounded-2xl border-4 border-[#2894a8] bg-white/95 p-5">
                    <div className="flex flex-wrap items-start justify-between gap-4">
                      <div>
                        <p className="font-pixel text-[8px] text-[#2894a8]">{submission.status.toUpperCase()} · ♥ {submission.likes_count}</p>
                        <h2 className="mt-2 font-pixel text-sm text-[#145c6a]">{submission.name}</h2>
                        <p className="mt-2 font-mono-tech text-xs text-[#285f6e]">{submission.description || "No description"}</p>
                        <p className="mt-2 font-mono-tech text-[11px] text-[#285f6e]">By {submission.author_name || "Anonymous"} · {submission.author_email || "No email"}</p>
                      </div>
                      {submission.status === "pending" && (
                        <div className="flex gap-2">
                          <button type="button" onClick={() => moderate(submission.id, "approved")} className="rounded-lg border-2 border-[#145c6a] bg-[#c7f23a] px-3 py-2 font-pixel text-[7px]">APPROVE</button>
                          <button type="button" onClick={() => moderate(submission.id, "rejected")} className="rounded-lg border-2 border-[#145c6a] bg-[#f49bba] px-3 py-2 font-pixel text-[7px]">REJECT</button>
                        </div>
                      )}
                    </div>
                  </article>
                ))}
                {submissions.length === 0 && <p className="rounded-xl border-2 border-dashed border-[#2894a8] bg-white p-6 text-center font-mono-tech text-sm">No submissions yet.</p>}
              </section>
            ) : (
              <section className="mt-6 grid gap-3 sm:grid-cols-2">
                {packs.map((pack) => (
                  <article key={pack.id} className="rounded-2xl border-4 border-[#2894a8] bg-white p-5">
                    <p className="font-mono-tech text-[10px] font-bold text-[#2894a8]">{pack.source.toUpperCase()} · ♥ {pack.likes_count}</p>
                    <h2 className="mt-2 font-pixel text-[11px] text-[#145c6a]">{pack.name}</h2>
                    <p className="mt-2 font-mono-tech text-xs">{pack.status === "available" ? `Available · ₹${pack.price_inr}` : "Coming soon"}</p>
                  </article>
                ))}
              </section>
            )}
          </>
        )}
      </main>
    </div>
  );
}
