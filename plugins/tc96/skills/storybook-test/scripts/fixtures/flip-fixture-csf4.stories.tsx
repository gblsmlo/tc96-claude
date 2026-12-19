import { expect, fn, screen, waitFor } from 'storybook/test'
import preview from '../.storybook/preview'

const Button = (props: { children: string; onClick: () => void }) => (
  <button type="button" onClick={props.onClick}>
    {props.children}
  </button>
)

const assertCalledOnce = async (spy: unknown) => {
  await expect(spy).toHaveBeenCalledOnce()
}

const meta = preview.meta({
  title: 'Fixture/FlipCsf4',
  component: Button,
  args: { children: 'Save', onClick: fn() },
})

export const PlainExpect = meta.story({
  play: async ({ args, canvas, userEvent }) => {
    await userEvent.click(canvas.getByRole('button', { name: 'Save' }))
    await expect(args.onClick).toHaveBeenCalledOnce()
  },
})

export const NegatedExpect = meta.story({
  play: async ({ args, canvas, userEvent }) => {
    await expect(canvas.getByRole('button', { name: 'Save' })).toBeVisible()
    await userEvent.tab()
    await expect(args.onClick).not.toHaveBeenCalled()
  },
})

export const ExpectInsideWaitFor = PlainExpect.extend({
  play: async ({ canvas, userEvent }) => {
    await userEvent.click(canvas.getByRole('button', { name: 'Save' }))
    await waitFor(() => expect(screen.getByRole('button', { name: 'Save' })).toBeVisible())
  },
})

export const OnlyHelper = meta.story({
  async play({ args, canvas, userEvent }) {
    await userEvent.click(canvas.getByRole('button', { name: 'Save' }))
    await assertCalledOnce(args.onClick)
  },
})
