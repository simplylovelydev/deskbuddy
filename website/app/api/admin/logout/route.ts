import { NextResponse } from "next/server";

export async function POST() {
  const response = NextResponse.json({ authenticated: false });
  response.cookies.delete("deskbuddy-admin-access");
  response.cookies.delete("deskbuddy-admin-refresh");
  return response;
}
