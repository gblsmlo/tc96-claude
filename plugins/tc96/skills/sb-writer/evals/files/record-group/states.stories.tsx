import { RecordGroup, RecordGroupRow } from '@tc96/patterns'
import { fn } from 'storybook/test'
import preview from '../../../.storybook/preview'
import {
  ComposedFilter,
  RecordGroupCanvas,
  recordGroupArgs,
} from './record-group-fixtures'

const meta = preview.meta({
  args: {
    ...recordGroupArgs,
    add: { ...recordGroupArgs.add, onClick: fn() },
  },
  component: RecordGroup,
  decorators: [RecordGroupCanvas],
  tags: ['!autodocs'],
  title: 'Patterns/RecordGroup/States',
})

/** The rows are out of the way; the user opens them from the title. */
export const Closed = meta.story({ args: { defaultOpen: false } })

/** The values are on their way; the user already reads the labels. */
export const Loading = meta.story({
  args: { loading: true, loadingLabel: 'Loading the contract' },
})

/** Nothing is known about the rows yet; the user waits for the first ones. */
export const LoadingWithoutRows = meta.story({
  args: {
    children: undefined,
    loading: true,
    loadingLabel: 'Loading the contract',
  },
})

/** One value is on its way; the user reads and uses the other rows. */
export const LoadingRow = meta.story({
  args: {
    children: (
      <>
        <RecordGroupRow label="Amount">$ 42,000</RecordGroupRow>
        <RecordGroupRow label="Paid" loading>
          70%
        </RecordGroupRow>
      </>
    ),
  },
})

/** There is no row to read; the user can still add the first one. */
export const Empty = meta.story({
  args: {
    children: undefined,
    empty: true,
    emptyLabel: 'No properties yet',
    open: true,
  },
})

/** The rows could not be loaded; the user reads why. */
export const ErrorMessage = meta.story({
  args: {
    children: undefined,
    error: 'The contract could not be loaded.',
  },
})

/** Nothing can be added now; the user can still read and close the group. */
export const DisabledAdd = meta.story({
  args: { add: { ...recordGroupArgs.add, disabled: true } },
})

/** Some rows are filtered out; the user reads how many values are chosen. */
export const ActiveFilter = meta.story({
  render: () => <ComposedFilter initialValues={{ type: ['contract'] }} />,
})
