const SECRET = 'local'
const paid = new Set<string>()

export const isPaid = (id: string) => paid.has(id)

export async function paymentCallback(request: Request): Promise<Response> {
  if (request.headers.get('x-signature') !== SECRET) return new Response(null, { status: 401 })
  const { id } = (await request.json()) as { id: string }
  paid.add(id)
  return new Response(null, { status: 204 })
}
