import { canApprove, type Quote } from "../../packages/core/quotes/schema";

const quotes = new Map<string, Quote>();

export function getQuote(id: string): Quote | undefined {
  return quotes.get(id);
}

export function saveQuote(quote: Quote): void {
  quotes.set(quote.id, quote);
}

export function approveFromLink(id: string, token: string): Quote {
  const quote = quotes.get(id);
  if (!quote || !canApprove(quote, token)) throw new Error("quote cannot be approved");
  const approved = { ...quote, status: "approved" as const };
  quotes.set(id, approved);
  return approved;
}
