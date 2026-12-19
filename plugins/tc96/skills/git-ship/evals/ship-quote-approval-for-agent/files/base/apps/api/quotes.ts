import type { Quote } from "../../packages/core/quotes/schema";

const quotes = new Map<string, Quote>();

export function getQuote(id: string): Quote | undefined {
  return quotes.get(id);
}

export function saveQuote(quote: Quote): void {
  quotes.set(quote.id, quote);
}
