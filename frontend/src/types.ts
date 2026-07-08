export interface AuthToken {
  access_token: string;
  token_type: string;
}

export interface UserResponse {
  id: number;
  email: string;
  username: string;
  created_at: string;
}

export interface UploadStatistics {
  processed_rows: number;
  inserted_rows: number;
  updated_duplicates: number;
  skipped_invalid_rows: number;
  total_indexed_transactions: number;
  mode: string;
}

export interface UploadResponse {
  status: string;
  message: string;
  statistics: UploadStatistics;
}

export interface SourceDocument {
  id: string;
  date: string;
  amount: number;
  category: string;
  description: string;
  merchant: string | null;
  currency: string;
  score: number | null;
}

export interface CategorySpend {
  category: string;
  total: number;
  count: number;
}

export interface MerchantSpend {
  merchant: string;
  total: number;
  count: number;
}

export interface MonthlySpend {
  month: string;
  total: number;
  count: number;
}

export interface RecurringCandidate {
  merchant: string;
  category: string;
  occurrences: number;
  average_amount: number;
}

export interface SpendingSummary {
  total_spending: number;
  transaction_count: number;
  spending_by_category: CategorySpend[];
  top_merchants: MerchantSpend[];
  monthly_summary: MonthlySpend[];
  recurring_candidates: RecurringCandidate[];
  biggest_expenses: SourceDocument[];
}

export interface QueryResponse {
  query: string;
  answer: string;
  sources: SourceDocument[];
  found_count: number;
  analytics: SpendingSummary | null;
}

export interface ChatMessage {
  role: "user" | "assistant";
  content: string;
  sources?: SourceDocument[];
}
