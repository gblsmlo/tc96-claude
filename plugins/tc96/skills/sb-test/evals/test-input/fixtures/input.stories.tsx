import type { Meta, StoryObj } from '@storybook/react-vite'
import { Input } from '@tc96/ui/input'

const sizes = ['sm', 'default', 'lg'] as const
const types = ['text', 'search', 'file'] as const

const meta = {
  title: 'Primitives/Input',
  component: Input,
  args: { placeholder: 'Type here' },
  argTypes: {
    size: { control: 'select', options: sizes },
    type: { control: 'select', options: types },
  },
  parameters: {
    controls: {
      include: [
        'size',
        'type',
        'placeholder',
        'disabled',
        'aria-invalid',
        'unstyled',
        'nativeInput',
      ],
    },
    docs: {
      description: {
        component:
          'A single-line text field. Always pair it with a visible label. For several lines of text, use a textarea.',
      },
    },
  },
} satisfies Meta<typeof Input>

export default meta

type Story = StoryObj<typeof meta>

export const Playground: Story = {}

export const Sizes: Story = {
  render: (args) => (
    <div className="flex w-64 flex-col gap-3">
      {sizes.map((size) => (
        <div className="grid gap-1.5" key={size}>
          <label htmlFor={`size-${size}`}>{size}</label>
          <Input {...args} id={`size-${size}`} size={size} />
        </div>
      ))}
    </div>
  ),
}

export const Types: Story = {
  render: (args) => (
    <div className="flex w-64 flex-col gap-3">
      {types.map((type) => (
        <div className="grid gap-1.5" key={type}>
          <label htmlFor={`type-${type}`}>{type}</label>
          <Input {...args} id={`type-${type}`} type={type} />
        </div>
      ))}
    </div>
  ),
}

export const States: Story = {
  render: (args) => (
    <div className="flex w-64 flex-col gap-3">
      <div className="grid gap-1.5">
        <label htmlFor="state-default">default</label>
        <Input {...args} id="state-default" />
      </div>
      <div className="grid gap-1.5">
        <label htmlFor="state-disabled">disabled</label>
        <Input {...args} id="state-disabled" disabled />
      </div>
      <div className="grid gap-1.5">
        <label htmlFor="state-invalid">invalid</label>
        <Input {...args} id="state-invalid" aria-invalid />
      </div>
      <div className="grid gap-1.5">
        <label htmlFor="state-unstyled">unstyled</label>
        <Input {...args} id="state-unstyled" unstyled />
      </div>
    </div>
  ),
}

export const LongText: Story = {
  args: {
    defaultValue: 'A value that is much longer than the field it is written in',
  },
  decorators: [
    (Story) => (
      <div style={{ width: 160 }}>
        <Story />
      </div>
    ),
  ],
}
