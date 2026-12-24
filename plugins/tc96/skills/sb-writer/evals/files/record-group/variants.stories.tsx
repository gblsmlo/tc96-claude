import { RecordGroup, RecordStatusBadge } from '@tc96/patterns'
import { fn } from 'storybook/test'
import preview from '../../../.storybook/preview'
import {
  RecordGroupCanvas,
  recordGroupArgs,
  recordGroupVariants,
} from './record-group-fixtures'

const meta = preview.meta({
  args: {
    ...recordGroupArgs,
    add: { ...recordGroupArgs.add, onClick: fn() },
  },
  component: RecordGroup,
  decorators: [RecordGroupCanvas],
  tags: ['!autodocs'],
  title: 'Patterns/RecordGroup/Variants',
})

/** To compare the surfaces before choosing one. */
export const All = meta.story({
  render: (args) => (
    <div className="flex flex-col gap-6">
      {recordGroupVariants.map((variant) => (
        <RecordGroup
          {...args}
          key={variant}
          title={variant}
          variant={variant}
        />
      ))}
    </div>
  ),
  tags: ['!test', '!manifest'],
})

/** For a group that stands apart from the page, its title inside the panel. */
export const Card = meta.story({ args: { variant: 'card' } })

/** For a group whose title stays on the page, above the panel of its rows. */
export const Inset = meta.story({ args: { variant: 'inset' } })

/** For a status whose color carries a meaning the user already knows. */
export const StatusBadgeCustomColor = meta.story({
  render: () => (
    <RecordStatusBadge color="var(--success-foreground)">
      Paid
    </RecordStatusBadge>
  ),
})
