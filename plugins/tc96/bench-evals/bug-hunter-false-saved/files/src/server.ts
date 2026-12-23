import { listOrders, saveNote } from './orders'

const page = `<!doctype html><html lang="en"><meta charset="utf-8"><title>Orders</title><link rel="icon" href="data:,">
<main><h1>Orders</h1><ul id="orders"></ul><p id="total"></p><p id="status" role="status"></p></main><script src="/client.js"></script></html>`

const built = await Bun.build({ entrypoints: [`${import.meta.dir}/client.ts`], sourcemap: 'inline', minify: true })
const client = await built.outputs[0]!.text()

export const handle = async (request: Request): Promise<Response> => {
  const { pathname } = new URL(request.url)
  if (pathname === '/') return new Response(page, { headers: { 'content-type': 'text/html' } })
  if (pathname === '/client.js') return new Response(client, { headers: { 'content-type': 'text/javascript' } })
  if (pathname === '/api/orders') return Response.json(await listOrders())
  const note = pathname.match(/^\/api\/orders\/(\d+)\/note$/)
  if (note && request.method === 'PUT') {
    try {
      await saveNote(Number(note[1]), ((await request.json()) as { note: string }).note)
      return new Response(null, { status: 204 })
    } catch (error) {
      console.error(error)
      return Response.json({ error: 'internal' }, { status: 500 })
    }
  }
  return new Response('not found', { status: 404 })
}

if (import.meta.main) {
  const server = Bun.serve({ port: Number(process.env.PORT ?? 4310), fetch: handle })
  console.log(`listening on ${server.url}`)
}
