import { RecordGroup, RecordGroupView } from '@tc96/patterns'
import { fn } from 'storybook/test'
import preview from '../../../.storybook/preview'
import {
  ContractRows,
  contractListSchema,
  contractListValue,
  contractMetricsColumnSchema,
  contractMetricsSchema,
  contractMetricsValue,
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
  title: 'Patterns/RecordGroup/Layouts',
})

/** For values the user compares down the end of the group. */
export const ValuesAtRowEnd = meta.story({
  args: { children: <ContractRows align="between" /> },
})

/** For entries that stand on their own, each one an item with an icon. */
export const List = meta.story({
  render: () => (
    <RecordGroupView schema={contractListSchema} value={contractListValue} />
  ),
})

/** For a few numbers the user reads at a glance. */
export const Metrics = meta.story({
  render: () => (
    <RecordGroupView
      schema={contractMetricsSchema}
      value={contractMetricsValue}
    />
  ),
})

/** For numbers in a column too narrow for two tiles side by side. */
export const MetricsInOneColumn = meta.story({
  render: () => (
    <RecordGroupView
      schema={contractMetricsColumnSchema}
      value={contractMetricsValue}
    />
  ),
})
