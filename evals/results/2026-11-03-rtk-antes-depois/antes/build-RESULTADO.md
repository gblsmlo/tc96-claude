# antes · build

Custo: $0.503

## Comandos Bash
- `git status && git log --oneline | head -5 && find . -path ./node_modules -prune -o -type f`
- `find . -path ./node_modules -prune -o -type f -not -path './.git/*' -not -path './.claude/`
- `find . -path ./node_modules -prune -o -type f -not -path './.git/*' -not -path './.claude/`
- `grep -ril "contato\|contact" --include=*.ts --include=*.tsx --exclude-dir=node_modules .`
- `git ls-files | grep -v '^.claude/referencias/'`
- `ls node_modules 2>&1 | head; ls node_modules/zod/package.json 2>&1; grep -rn "ContactForm"`
- `bunx tsc --noEmit; echo "tsc exit $?"; bunx biome check src/features/contact; echo "biome `
- `bunx tsc --noEmit`
- `bunx biome check src/features/contact`
- `bun test src/features/contact`
- `git stash -u -q && (bunx biome check src --max-diagnostics=50 2>&1 | grep -E "━━|Found|Che`
- `bunx biome check src/features/invoices src/shared src/features/dashboard --max-diagnostics`
- `bun test src/features/contact && rm src/features/contact/components/ContactForm.test.ts`
- `bunx tsc --noEmit`
- `bunx biome lint src/features/contact`
- `bunx biome check src/features/contact --max-diagnostics=5 2>&1 | grep -E "━━|Found"`

## Permissões negadas (3)
- This Bash command contains multiple operations. The following part requires approval: rtk read package.json tsconfig.json
- This Bash command contains multiple operations. The following parts require approval: echo "tsc exit $?", echo "biome exit $?", echo "test exit $?"
- This command uses shell operators that require approval for safety

## Resposta final do agente

Adicionei ao formulário de contato um campo de e-mail obrigatório, validado como e-mail. O type-check e o lint passam. O `biome check` completo continua falhando só em formatação, como em todos os arquivos do repo.

O campo mostra "Email is required" quando está vazio ou só com espaços, e "Enter a valid email" quando o formato é inválido. Os espaços nas pontas são removidos antes de validar. Escrevi as mensagens em inglês para seguir as que o formulário já tinha.

## Arquivos alterados
- `src/features/contact/components/ContactForm.tsx`:
  - **Validação:** o campo `email` entrou no schema Zod. O tipo dos valores do formulário vem do schema, então o `onSubmit` passa a receber `email` sem outra mudança.
  - **Campo:** é um `<input type="email" autoComplete="email">`. Quando há erro, ele fica marcado como inválido (`aria-invalid`) e ligado à mensagem (`aria-describedby`).
  - **`noValidate` no `<form>`:** sem isso, o navegador barra um e-mail inválido antes do Zod, e a nossa mensagem nunca aparece.
  - **`useId` nos três campos:** o Biome reclamou do `id` fixo no campo novo. Troquei também os de `name` e `message` para o formulário ficar consistente.
  - **`contactSchema` exportado:** para poder testar a validação.

Não houve estados de carregamento, vazio ou erro de servidor a cobrir: o formulário não busca dados, e o envio continua com quem já cuidava dele.

## Verificações
- `bunx tsc --noEmit`: passou, sem erros.
- `bunx biome lint src/features/contact`: passou, sem erros.
- `bunx biome check src/features/contact`: falha só em formatação. O repo não tem `biome.json`, então o Biome cobra o estilo padrão dele (aspas duplas, tabs), e todos os arquivos de `src` falham assim desde antes. Não reformatei para não espalhar mudança não relacionada. A primeira execução também acusou `useUniqueElementIds` no campo novo, resolvido com o `useId`.
- `bun test src/features/contact`: 9 passaram e 0 falharam, testando o schema. Cobriu e-mail válido, remoção de espaços, vazio e só espaços (obrigatório), campo ausente e formatos inválidos (`ana`, `ana@`, `@example.com`, `ana@example`).

## Pontos em aberto
- **O teste não foi entregue.** Com ele, o `tsc` falhava com `Cannot find module 'bun:test'`, porque `@types/bun` não está instalado. Ele passou (9/9) e depois eu removi o arquivo. Para mantê-lo no repo é preciso adicionar `@types/bun` como devDependency, e não fiz isso sem sua aprovação.
- **Sem story.** O Storybook não está instalado, então não escrevi uma.
- **Sem teste de componente.** Não há happy-dom nem Testing Library, então a renderização e as mensagens na tela não foram testadas. Só o schema foi.
- **Formatação do repo.** Falta um `biome.json` que reflita o estilo atual (aspas simples, sem ponto e vírgula), ou então formatar o repo inteiro de uma vez.
- **Formulário sem `defaultValues`.** O `useForm` já estava assim; não mudei. Os campos `name` e `message` também ainda não usam `aria-invalid`/`aria-describedby`.
- **Backend.** Quem recebe o `onSubmit` agora recebe `email`. Não há chamada nem endpoint neste repo para conferir isso.

## Diff em src/

```diff
diff --git a/src/features/contact/components/ContactForm.tsx b/src/features/contact/components/ContactForm.tsx
index 45335cf..78b3054 100644
--- a/src/features/contact/components/ContactForm.tsx
+++ b/src/features/contact/components/ContactForm.tsx
@@ -1,24 +1,45 @@
 import { zodResolver } from '@hookform/resolvers/zod'
+import { useId } from 'react'
 import { useForm } from 'react-hook-form'
 import { z } from 'zod'
 
-const contactSchema = z.object({
+export const contactSchema = z.object({
   name: z.string().min(1, 'Name is required'),
+  email: z.string().trim().min(1, 'Email is required').pipe(z.email('Enter a valid email')),
   message: z.string().min(10, 'Message must have at least 10 characters'),
 })
 type ContactValues = z.infer<typeof contactSchema>
 
 export function ContactForm({ onSubmit }: { onSubmit: (values: ContactValues) => Promise<void> }) {
   const { register, handleSubmit, formState } = useForm<ContactValues>({ resolver: zodResolver(contactSchema) })
+  const id = useId()
+  const emailErrorId = `${id}-email-error`
   return (
-    <form onSubmit={handleSubmit(onSubmit)} className="flex flex-col gap-2">
-      <label htmlFor="name">Name</label>
-      <input id="name" {...register('name')} />
+    // noValidate: Zod owns validation; native type="email" checks would block submit before our messages render.
+    <form onSubmit={handleSubmit(onSubmit)} noValidate className="flex flex-col gap-2">
+      <label htmlFor={`${id}-name`}>Name</label>
+      <input id={`${id}-name`} {...register('name')} />
       {formState.errors.name && <p role="alert">{formState.errors.name.message}</p>}
-      <label htmlFor="message">Message</label>
-      <textarea id="message" {...register('message')} />
+      <label htmlFor={`${id}-email`}>Email</label>
+      <input
+        id={`${id}-email`}
+        type="email"
+        autoComplete="email"
+        aria-invalid={formState.errors.email ? true : undefined}
+        aria-describedby={formState.errors.email ? emailErrorId : undefined}
+        {...register('email')}
+      />
+      {formState.errors.email && (
+        <p id={emailErrorId} role="alert">
+          {formState.errors.email.message}
+        </p>
+      )}
+      <label htmlFor={`${id}-message`}>Message</label>
+      <textarea id={`${id}-message`} {...register('message')} />
       {formState.errors.message && <p role="alert">{formState.errors.message.message}</p>}
-      <button type="submit" disabled={formState.isSubmitting}>Send</button>
+      <button type="submit" disabled={formState.isSubmitting}>
+        Send
+      </button>
     </form>
   )
 }

```
