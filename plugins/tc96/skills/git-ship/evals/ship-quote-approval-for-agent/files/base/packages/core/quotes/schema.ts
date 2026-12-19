export type QuoteStatus = "draft" | "sent";

export interface Quote {
  id: string;
  customerEmail: string;
  status: QuoteStatus;
}
