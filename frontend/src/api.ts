import type { AuthToken, QueryResponse, SpendingSummary, UploadResponse, UserResponse } from "./types";

const API_BASE_URL = import.meta.env.VITE_API_BASE_URL ?? "http://localhost:8000";

async function request<T>(path: string, options: RequestInit = {}): Promise<T> {
  const response = await fetch(`${API_BASE_URL}${path}`, options);
  const payload = (await response.json().catch(() => null)) as { detail?: string } | null;

  if (!response.ok) {
    throw new Error(payload?.detail ?? `Request failed with status ${response.status}`);
  }

  return payload as T;
}

export async function registerUser(email: string, username: string, password: string): Promise<UserResponse> {
  return request<UserResponse>("/api/v1/auth/register", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ email, username, password }),
  });
}

export async function loginUser(username: string, password: string): Promise<AuthToken> {
  const body = new URLSearchParams();
  body.set("username", username);
  body.set("password", password);

  return request<AuthToken>("/api/v1/auth/login", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body,
  });
}

export async function uploadTransactions(token: string, file: File): Promise<UploadResponse> {
  const formData = new FormData();
  formData.append("file", file);

  return request<UploadResponse>("/api/v1/transactions/upload", {
    method: "POST",
    headers: { Authorization: `Bearer ${token}` },
    body: formData,
  });
}

export async function getStats(token: string): Promise<SpendingSummary> {
  return request<SpendingSummary>("/api/v1/transactions/stats", {
    headers: { Authorization: `Bearer ${token}` },
  });
}

export async function askAssistant(token: string, query: string): Promise<QueryResponse> {
  return request<QueryResponse>("/api/v1/assistant/query", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ query }),
  });
}
