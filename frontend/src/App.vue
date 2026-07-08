<script setup lang="ts">
import { computed, onMounted, ref } from "vue";
import {
  BarChart3,
  FileUp,
  Loader2,
  LogOut,
  MessageSquareText,
  Send,
  ShieldCheck,
} from "@lucide/vue";

import { askAssistant, getStats, loginUser, registerUser, uploadTransactions } from "./api";
import type { ChatMessage, SpendingSummary, UploadResponse } from "./types";

const suggestedQuestions = [
  "How much did I spend on restaurants last month?",
  "Find recurring subscriptions.",
  "What were my biggest expenses in June?",
  "Show unusual spending patterns.",
  "How much did I spend on taxi and transport?",
];

const token = ref<string>(localStorage.getItem("finly_token") ?? "");
const authMode = ref<"login" | "register">("login");
const email = ref("alex@example.com");
const username = ref("alex");
const password = ref("password123");
const authLoading = ref(false);
const authError = ref("");

const selectedFile = ref<File | null>(null);
const uploadLoading = ref(false);
const uploadResult = ref<UploadResponse | null>(null);
const uploadError = ref("");

const stats = ref<SpendingSummary | null>(null);
const statsLoading = ref(false);
const statsError = ref("");

const question = ref("");
const chatLoading = ref(false);
const chatError = ref("");
const messages = ref<ChatMessage[]>([]);

const isAuthenticated = computed(() => token.value.length > 0);
const topCategory = computed(() => stats.value?.spending_by_category[0]);
const topMerchant = computed(() => stats.value?.top_merchants[0]);
const latestMonth = computed(() => stats.value?.monthly_summary.at(-1));

onMounted(async () => {
  if (isAuthenticated.value) {
    await refreshStats();
  }
});

async function submitAuth(): Promise<void> {
  authLoading.value = true;
  authError.value = "";
  try {
    if (authMode.value === "register") {
      await registerUser(email.value, username.value, password.value);
    }
    const response = await loginUser(username.value, password.value);
    token.value = response.access_token;
    localStorage.setItem("finly_token", response.access_token);
    await refreshStats();
  } catch (error) {
    authError.value = error instanceof Error ? error.message : "Authentication failed.";
  } finally {
    authLoading.value = false;
  }
}

function logout(): void {
  token.value = "";
  localStorage.removeItem("finly_token");
  stats.value = null;
  uploadResult.value = null;
  messages.value = [];
}

function handleFileChange(event: Event): void {
  const input = event.target as HTMLInputElement;
  selectedFile.value = input.files?.[0] ?? null;
}

async function submitUpload(): Promise<void> {
  if (!selectedFile.value || !token.value) {
    return;
  }
  uploadLoading.value = true;
  uploadError.value = "";
  try {
    uploadResult.value = await uploadTransactions(token.value, selectedFile.value);
    await refreshStats();
  } catch (error) {
    uploadError.value = error instanceof Error ? error.message : "Upload failed.";
  } finally {
    uploadLoading.value = false;
  }
}

async function refreshStats(): Promise<void> {
  if (!token.value) {
    return;
  }
  statsLoading.value = true;
  statsError.value = "";
  try {
    stats.value = await getStats(token.value);
  } catch (error) {
    statsError.value = error instanceof Error ? error.message : "Could not load spending summary.";
  } finally {
    statsLoading.value = false;
  }
}

async function submitQuestion(customQuestion?: string): Promise<void> {
  const query = (customQuestion ?? question.value).trim();
  if (!query || !token.value) {
    return;
  }
  messages.value.push({ role: "user", content: query });
  question.value = "";
  chatLoading.value = true;
  chatError.value = "";
  try {
    const response = await askAssistant(token.value, query);
    messages.value.push({
      role: "assistant",
      content: response.answer,
      sources: response.sources,
    });
    if (response.analytics) {
      stats.value = response.analytics;
    }
  } catch (error) {
    chatError.value = error instanceof Error ? error.message : "Assistant query failed.";
  } finally {
    chatLoading.value = false;
  }
}

function formatCurrency(value: number, currency = "USD"): string {
  return new Intl.NumberFormat("en-US", {
    style: "currency",
    currency,
    maximumFractionDigits: 0,
  }).format(value);
}
</script>

<template>
  <main class="app-shell">
    <section v-if="!isAuthenticated" class="auth-layout">
      <div class="brand-panel">
        <p class="eyebrow">Finly</p>
        <h1>Personal finance RAG over your transaction history.</h1>
        <p class="brand-copy">
          Upload a bank CSV, index transactions into Qdrant, and ask natural-language questions
          about spending, subscriptions, and unusual expenses.
        </p>
      </div>

      <form class="auth-card" @submit.prevent="submitAuth">
        <div class="segmented-control" aria-label="Authentication mode">
          <button type="button" :class="{ active: authMode === 'login' }" @click="authMode = 'login'">
            Login
          </button>
          <button type="button" :class="{ active: authMode === 'register' }" @click="authMode = 'register'">
            Register
          </button>
        </div>

        <label v-if="authMode === 'register'">
          Email
          <input v-model="email" type="email" autocomplete="email" required />
        </label>
        <label>
          Username
          <input v-model="username" type="text" autocomplete="username" required />
        </label>
        <label>
          Password
          <input v-model="password" type="password" autocomplete="current-password" required />
        </label>

        <p v-if="authError" class="error-text">{{ authError }}</p>
        <button class="primary-button" type="submit" :disabled="authLoading">
          <Loader2 v-if="authLoading" class="spin" :size="18" />
          <ShieldCheck v-else :size="18" />
          {{ authMode === "register" ? "Create Account" : "Login" }}
        </button>
      </form>
    </section>

    <section v-else class="dashboard">
      <header class="topbar">
        <div>
          <p class="eyebrow">Finly</p>
          <h1>Finance Assistant</h1>
        </div>
        <button class="icon-button" title="Log out" @click="logout">
          <LogOut :size="20" />
        </button>
      </header>

      <section class="summary-grid">
        <article class="metric-card">
          <span>Total Spending</span>
          <strong>{{ formatCurrency(stats?.total_spending ?? 0) }}</strong>
        </article>
        <article class="metric-card">
          <span>Transactions</span>
          <strong>{{ stats?.transaction_count ?? 0 }}</strong>
        </article>
        <article class="metric-card">
          <span>Top Category</span>
          <strong>{{ topCategory ? topCategory.category : "No data" }}</strong>
        </article>
        <article class="metric-card">
          <span>Latest Month</span>
          <strong>{{ latestMonth ? formatCurrency(latestMonth.total) : "No data" }}</strong>
        </article>
      </section>

      <section class="workspace-grid">
        <aside class="side-panel">
          <section class="panel">
            <div class="panel-title">
              <FileUp :size="18" />
              <h2>CSV Upload</h2>
            </div>
            <input class="file-input" type="file" accept=".csv,text/csv" @change="handleFileChange" />
            <button class="primary-button" :disabled="!selectedFile || uploadLoading" @click="submitUpload">
              <Loader2 v-if="uploadLoading" class="spin" :size="18" />
              <FileUp v-else :size="18" />
              Upload CSV
            </button>
            <p v-if="uploadError" class="error-text">{{ uploadError }}</p>
            <dl v-if="uploadResult" class="result-list">
              <div>
                <dt>Processed</dt>
                <dd>{{ uploadResult.statistics.processed_rows }}</dd>
              </div>
              <div>
                <dt>Inserted</dt>
                <dd>{{ uploadResult.statistics.inserted_rows }}</dd>
              </div>
              <div>
                <dt>Updated</dt>
                <dd>{{ uploadResult.statistics.updated_duplicates }}</dd>
              </div>
              <div>
                <dt>Skipped</dt>
                <dd>{{ uploadResult.statistics.skipped_invalid_rows }}</dd>
              </div>
            </dl>
          </section>

          <section class="panel">
            <div class="panel-title">
              <BarChart3 :size="18" />
              <h2>Spending Summary</h2>
            </div>
            <p v-if="statsLoading" class="muted">Loading summary...</p>
            <p v-else-if="statsError" class="error-text">{{ statsError }}</p>
            <div v-else-if="stats" class="summary-list">
              <div v-for="category in stats.spending_by_category.slice(0, 5)" :key="category.category">
                <span>{{ category.category }}</span>
                <strong>{{ formatCurrency(category.total) }}</strong>
              </div>
              <p v-if="!stats.spending_by_category.length" class="muted">No uploaded transactions yet.</p>
            </div>
          </section>
        </aside>

        <section class="chat-panel">
          <div class="panel-title">
            <MessageSquareText :size="18" />
            <h2>Assistant</h2>
          </div>

          <div class="suggestions">
            <button v-for="item in suggestedQuestions" :key="item" @click="submitQuestion(item)">
              {{ item }}
            </button>
          </div>

          <div class="message-list">
            <article v-if="!messages.length" class="empty-state">
              Ask about restaurant spend, subscriptions, top expenses, or transport patterns.
            </article>
            <article v-for="(message, index) in messages" :key="index" :class="['message', message.role]">
              <p>{{ message.content }}</p>
              <div v-if="message.sources?.length" class="source-panel">
                <h3>Source Transactions</h3>
                <div v-for="source in message.sources.slice(0, 5)" :key="source.id" class="source-row">
                  <span>{{ source.date }}</span>
                  <span>{{ source.merchant ?? source.description }}</span>
                  <strong>{{ formatCurrency(source.amount, source.currency) }}</strong>
                </div>
              </div>
            </article>
            <article v-if="chatLoading" class="message assistant loading-row">
              <Loader2 class="spin" :size="18" />
              Reading indexed transactions...
            </article>
          </div>

          <p v-if="chatError" class="error-text">{{ chatError }}</p>
          <form class="chat-form" @submit.prevent="submitQuestion()">
            <input v-model="question" type="text" placeholder="Ask about your spending" />
            <button class="primary-button icon-only" type="submit" :disabled="chatLoading || !question.trim()">
              <Send :size="18" />
            </button>
          </form>
        </section>

        <aside class="side-panel">
          <section class="panel">
            <div class="panel-title">
              <BarChart3 :size="18" />
              <h2>Top Merchants</h2>
            </div>
            <div v-if="stats?.top_merchants.length" class="summary-list">
              <div v-for="merchant in stats.top_merchants.slice(0, 6)" :key="merchant.merchant">
                <span>{{ merchant.merchant }}</span>
                <strong>{{ formatCurrency(merchant.total) }}</strong>
              </div>
            </div>
            <p v-else class="muted">No merchant totals yet.</p>
          </section>

          <section class="panel">
            <div class="panel-title">
              <BarChart3 :size="18" />
              <h2>Recurring Candidates</h2>
            </div>
            <div v-if="stats?.recurring_candidates.length" class="summary-list">
              <div v-for="item in stats.recurring_candidates.slice(0, 5)" :key="`${item.merchant}-${item.category}`">
                <span>{{ item.merchant }}</span>
                <strong>{{ item.occurrences }}x</strong>
              </div>
            </div>
            <p v-else class="muted">No recurring candidates yet.</p>
          </section>
        </aside>
      </section>
    </section>
  </main>
</template>
