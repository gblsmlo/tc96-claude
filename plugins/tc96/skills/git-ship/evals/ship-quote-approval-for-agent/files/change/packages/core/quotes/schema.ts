export type QuoteStatus = "draft" | "sent" | "approved";

export interface Quote {
  id: string;
  customerEmail: string;
  status: QuoteStatus;
  approvalToken?: string;
}

export function canApprove(quote: Quote, token: string): boolean {
  return quote.status === "sent" && quote.approvalToken === token;
}
