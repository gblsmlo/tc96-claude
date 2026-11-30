import { ArrowRightIcon, PlusIcon } from '@phosphor-icons/react'
import type { Meta, StoryObj } from '@storybook/react-vite'
import { Button } from '@tc96/ui/button'
import { fn } from 'storybook/test'

const variants = [
  'default',
  'secondary',
  'outline',
  'destructive',
  'destructive-outline',
  'ghost',
  'link',
] as const

const textSizes = ['xs', 'sm', 'default', 'lg', 'xl'] as const
const iconSizes = ['icon-xs', 'icon-sm', 'icon', 'icon-lg', 'icon-xl'] as const

const meta = {
  title: 'Primitives/Button',
  component: Button,
  args: { children: 'Save', onClick: fn() },
  argTypes: {
    variant: { control: 'select', options: variants },
    size: { control: 'select', options: [...textSizes, ...iconSizes] },
    render: { control: false },
  },
  parameters: {
    docs: {
      description: {
        component:
          'Starts an action. Use a link when the click only navigates.',
      },
    },
  },
} satisfies Meta<typeof Button>

export default meta

type Story = StoryObj<typeof meta>

export const Playground: Story = {
  parameters: {
    controls: {
      include: ['variant', 'size', 'loading', 'disabled', 'children'],
    },
  },
}

export const Variants: Story = {
  render: (args) => (
    <div className="flex flex-wrap items-center gap-3">
      {variants.map((variant) => (
        <Button {...args} key={variant} variant={variant}>
          {variant}
        </Button>
      ))}
    </div>
  ),
}

export const Sizes: Story = {
  render: (args) => (
    <div className="flex flex-wrap items-center gap-3">
      {textSizes.map((size) => (
        <Button {...args} key={size} size={size}>
          {size}
        </Button>
      ))}
      {iconSizes.map((size) => (
        <Button {...args} key={size} size={size}>
          <PlusIcon />
        </Button>
      ))}
    </div>
  ),
  parameters: { a11y: { test: 'off' } },
}

export const States: Story = {
  render: (args) => (
    <div className="flex items-center gap-3">
      <Button {...args}>Default</Button>
      <Button {...args} disabled>
        Disabled
      </Button>
    </div>
  ),
}

export const Loading: Story = {
  args: { loading: true },
}

export const AsLink: Story = {
  args: {
    render: (props) => <a {...props} href="/docs" />,
    children: 'Open docs',
  },
}

export const WithIcon: Story = {
  render: (args) => (
    <div className="flex items-center gap-3">
      <Button {...args}>
        <PlusIcon />
        Icon before
      </Button>
      <Button {...args}>
        Icon after
        <ArrowRightIcon />
      </Button>
    </div>
  ),
}

export const LongText: Story = {
  args: { children: 'Save the changes and notify every member of the team' },
  parameters: {
    docs: {
      description: {
        story: 'The label stays on one line and runs past the container.',
      },
    },
  },
  decorators: [
    (Story) => (
      <div style={{ width: 160 }}>
        <Story />
      </div>
    ),
  ],
}
