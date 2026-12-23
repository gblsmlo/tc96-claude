import type { Meta, StoryObj } from '@storybook/react-vite'
import { expect, fn, screen, waitFor } from 'storybook/test'

const Button = (props: { children: string; onClick: () => void }) => (
  <button type="button" onClick={props.onClick}>
    {props.children}
  </button>
)

const assertCalledOnce = async (spy: unknown) => {
  await expect(spy).toHaveBeenCalledOnce()
}

const meta = {
  title: 'Fixture/FlipCsf3',
  component: Button,
  args: { children: 'Save', onClick: fn() },
} satisfies Meta<typeof Button>
export default meta
type Story = StoryObj<typeof meta>

export const PlainExpect: Story = {
  play: async ({ args, canvas, userEvent }) => {
    await userEvent.click(canvas.getByRole('button', { name: 'Save' }))
    await expect(args.onClick).toHaveBeenCalledOnce()
  },
}

export const NegatedExpect: Story = {
  play: async ({ args, canvas, userEvent }) => {
    await expect(canvas.getByRole('button', { name: 'Save' })).toBeVisible()
    await userEvent.tab()
    await expect(args.onClick).not.toHaveBeenCalled()
  },
}

export const ExpectInsideWaitFor: Story = {
  play: async ({ canvas, userEvent }) => {
    await userEvent.click(canvas.getByRole('button', { name: 'Save' }))
    await waitFor(() => expect(screen.getByRole('button', { name: 'Save' })).toBeVisible())
  },
}

export const OnlyHelper: Story = {
  play: async ({ args, canvas, userEvent }) => {
    await userEvent.click(canvas.getByRole('button', { name: 'Save' }))
    await assertCalledOnce(args.onClick)
  },
}
