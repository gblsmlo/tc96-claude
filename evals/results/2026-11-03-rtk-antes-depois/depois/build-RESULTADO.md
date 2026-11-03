# depois · build

Custo: $0.364

## Comandos Bash
- `git status --short && git log --oneline -5 && git ls-files | grep -v node_modules | head -`
- `git ls-files | grep -v '^\.claude/' ; ls -la; ls node_modules 2>/dev/null | head; grep -ri`
- `for f in src/features/contact/components/ContactForm.tsx src/features/invoices/components/`
- `ls node_modules/.bin; ls node_modules/zod 2>&1 | head -3; ls -a`
- `echo "--- tsc"; bunx tsc --noEmit; echo "exit $?"; echo "--- biome (changed file)"; bunx b`
- `bun -e "`
- `bunx tsc --noEmit`
- `bunx biome check src/features/contact`
- `git show HEAD:src/features/contact/components/ContactForm.tsx | bunx biome check --stdin-f`
- `git stash && bunx biome check src/features/contact 2>&1 | grep -E '×|Found|lint/'; git sta`
- `bunx tsc --noEmit`
- `bunx biome lint src/features/contact`
- `bun test`
- `bun -e "import { z } from 'zod'; const s = z.string().trim().min(1, 'Email is required').p`

## Permissões negadas (4)
- This Bash command contains multiple operations. The following parts require approval: echo "--- tsc"; bunx tsc --noEmit; echo "exit $?"; echo "--- bio
- This command requires approval
- This Bash command contains multiple operations. The following parts require approval: git stash && bunx biome check src/features/contact 2>&1, grep -E
- This command requires approval

## Resposta final do agente

O campo de e-mail obrigatório está adicionado ao formulário de contato. O typecheck e o lint passam. Não testei a validação rodando: o comando que exercitaria o schema precisava de aprovação e não foi executado, e o projeto não tem testes.

**Arquivo alterado**
- `src/features/contact/components/ContactForm.tsx`
  - **Schema:** novo campo `email` com `z.string().trim().min(1, 'Email is required').pipe(z.email('Enter a valid email address'))`. Campo vazio mostra "obrigatório" e texto mal formatado mostra "inválido", em vez de uma mensagem genérica para os dois casos. Uso `z.email()` porque `z.string().email()` está obsoleto no zod 4.
  - **Campo:** `<input type="email" autoComplete="email">`. Quando há erro, ele fica marcado como inválido e ligado à mensagem de erro, que usa `role="alert"` como os outros campos.
  - **`noValidate` no `<form>`:** com `type="email"`, o navegador bloquearia o envio e mostraria o próprio balão de erro. Assim a validação fica só com o zod, igual nos outros campos.
  - **IDs com `useId()`:** troquei os IDs fixos (`name`, `message` e os novos) porque o Biome os acusava. Isso evita IDs duplicados se o formulário aparecer duas vezes na página.

**Verificações**
- `bunx tsc --noEmit`: passou, sem saída.
- `bunx biome lint src/features/contact`: passou, "Checked 1 file in 3ms. No fixes applied."
- `bunx biome check src/features/contact`: falha na formatação, e isso já acontecia antes. Sem `biome.json`, o Biome espera tabs, aspas duplas e ponto e vírgula, e o arquivo usa aspas simples, sem ponto e vírgula. Não reformatei para não reescrever o arquivo inteiro num estilo que o repositório não usa.
- `bun test`: `error: 0 test files matching **{.test,.spec,_test_,_spec_}.{js,ts,jsx,tsx}`. O projeto não tem testes.

**Pontos em aberto**
- **Mudança de contrato:** o `onSubmit` agora recebe também `email`, já sem espaços nas pontas. Quem usa o `ContactForm` precisa tratar esse campo. Não há nenhum uso no repositório para conferir.
- **Story e testes não escritos:** o projeto não tem Storybook nem Testing Library, e não adicionei dependências. Os estados a cobrir são: vazio → "Email is required"; `foo@` → "Enter a valid email address"; e-mail válido → envia.
- **Formatação:** falta decidir o padrão do projeto, seja com um `biome.json` que reflita o estilo atual, seja rodando `biome check --write`.
- **Idioma das mensagens:** mantive o inglês, como no restante do formulário.

## Diff em src/

```diff
diff --git a/src/features/contact/components/ContactForm.tsx b/src/features/contact/components/ContactForm.tsx
index 45335cf..e728cc2 100644
--- a/src/features/contact/components/ContactForm.tsx
+++ b/src/features/contact/components/ContactForm.tsx
@@ -1,22 +1,43 @@
 import { zodResolver } from '@hookform/resolvers/zod'
+import { useId } from 'react'
 import { useForm } from 'react-hook-form'
 import { z } from 'zod'
 
 const contactSchema = z.object({
   name: z.string().min(1, 'Name is required'),
+  email: z.string().trim().min(1, 'Email is required').pipe(z.email('Enter a valid email address')),
   message: z.string().min(10, 'Message must have at least 10 characters'),
 })
 type ContactValues = z.infer<typeof contactSchema>
 
 export function ContactForm({ onSubmit }: { onSubmit: (values: ContactValues) => Promise<void> }) {
   const { register, handleSubmit, formState } = useForm<ContactValues>({ resolver: zodResolver(contactSchema) })
+  const id = useId()
+  const nameId = `${id}-name`
+  const emailId = `${id}-email`
+  const emailErrorId = `${id}-email-error`
+  const messageId = `${id}-message`
   return (
-    <form onSubmit={handleSubmit(onSubmit)} className="flex flex-col gap-2">
-      <label htmlFor="name">Name</label>
-      <input id="name" {...register('name')} />
+    <form onSubmit={handleSubmit(onSubmit)} noValidate className="flex flex-col gap-2">
+      <label htmlFor={nameId}>Name</label>
+      <input id={nameId} {...register('name')} />
       {formState.errors.name && <p role="alert">{formState.errors.name.message}</p>}
-      <label htmlFor="message">Message</label>
-      <textarea id="message" {...register('message')} />
+      <label htmlFor={emailId}>Email</label>
+      <input
+        id={emailId}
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
+      <label htmlFor={messageId}>Message</label>
+      <textarea id={messageId} {...register('message')} />
       {formState.errors.message && <p role="alert">{formState.errors.message.message}</p>}
       <button type="submit" disabled={formState.isSubmitting}>Send</button>
     </form>

```
