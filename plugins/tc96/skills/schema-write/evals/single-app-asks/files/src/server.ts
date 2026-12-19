import { Elysia } from 'elysia'

export const app = new Elysia().get('/health', () => ({ ok: true }))

export type App = typeof app
