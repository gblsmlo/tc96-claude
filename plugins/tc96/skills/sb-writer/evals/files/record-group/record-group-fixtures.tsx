import {
  CalendarDotsIcon,
  CurrencyDollarIcon,
  HashIcon,
  PercentIcon,
  ReceiptIcon,
  ShapesIcon,
} from '@phosphor-icons/react'
import type { Decorator } from '@storybook/react-vite'
import {
  DateProperty,
  defineRecordGroup,
  type PropertyOption,
  RecordGroup,
  RecordGroupFilter,
  type RecordGroupFilterValues,
  RecordGroupItem,
  RecordGroupLink,
  type RecordGroupProps,
  RecordGroupRow,
  type RecordGroupRowAlign,
  RecordGroupSubgroup,
  type RecordGroupValue,
  type RecordGroupVariant,
  RecordStatusBadge,
  SelectProperty,
  TextProperty,
} from '@tc96/patterns'
import { Button } from '@tc96/primitives/button'
import { Input } from '@tc96/primitives/input'
import {
  createVocabularyOptions,
  defineStatusAppearance,
  enVocabularyLabels,
} from '@tc96/primitives/lib/vocabulary'
import { useState } from 'react'

export const RecordGroupCanvas: Decorator = (Story) => (
  <div className="w-96 max-w-full">
    <Story />
  </div>
)

export function ContractRows({
  align,
}: Readonly<{ align?: RecordGroupRowAlign }>) {
  return (
    <>
      <RecordGroupRow
        align={align}
        label="Amount"
        leading={<CurrencyDollarIcon aria-hidden />}
      >
        <TextProperty value="$ 42,000" variant="plain" />
      </RecordGroupRow>
      <RecordGroupRow
        align={align}
        label="Paid"
        leading={<PercentIcon aria-hidden />}
      >
        <TextProperty value="70%" variant="plain" />
      </RecordGroupRow>
      <RecordGroupRow
        align={align}
        label="Installments"
        leading={<HashIcon aria-hidden />}
      >
        <TextProperty value="12" variant="plain" />
      </RecordGroupRow>
      <RecordGroupRow
        align={align}
        label="Next due"
        leading={<CalendarDotsIcon aria-hidden />}
      >
        <DateProperty readOnly value="2026-10-21" variant="plain" />
      </RecordGroupRow>
    </>
  )
}

export const recordGroupArgs = {
  add: { label: 'Add property' },
  children: <ContractRows />,
  footer: <Button variant="ghost">View history</Button>,
  title: 'Contract',
} satisfies RecordGroupProps

export const recordGroupVariants = [
  'plain',
  'card',
  'inset',
] as const satisfies readonly RecordGroupVariant[]

export const contractListSchema = defineRecordGroup({
  display: 'list',
  title: 'Contract',
})

export const contractListValue: RecordGroupValue<typeof contractListSchema> = [
  { icon: 'amount', id: 'amount', text: '$ 42,000', title: 'Amount' },
  { icon: 'status', id: 'paid', text: '70%', title: 'Paid' },
  { icon: 'charge', id: 'installments', text: '12', title: 'Installments' },
  { icon: 'due', id: 'due', text: 'Oct 21', title: 'Next due' },
]

const contractMetrics = [
  { icon: 'amount', id: 'amount', label: 'Amount' },
  { icon: 'status', id: 'paid', label: 'Paid' },
  { icon: 'charge', id: 'installments', label: 'Installments' },
  { icon: 'due', id: 'due', label: 'Next due' },
] as const

export const contractMetricsSchema = defineRecordGroup({
  display: 'metrics',
  metrics: contractMetrics,
  title: 'Contract',
})

export const contractMetricsColumnSchema = defineRecordGroup({
  columns: 1,
  display: 'metrics',
  metrics: contractMetrics,
  title: 'Contract',
})

export const contractMetricsValue: RecordGroupValue<
  typeof contractMetricsSchema
> = {
  amount: { value: '$ 42,000' },
  due: { value: 'Oct 21' },
  installments: { value: 12 },
  paid: { progress: 0.7, value: '70%' },
}

export const linkedRecordsSchema = defineRecordGroup({
  actions: [
    { id: 'edit', label: 'Edit' },
    { id: 'duplicate', label: 'Duplicate' },
    { destructive: true, id: 'unlink', label: 'Unlink' },
  ],
  display: 'list',
  icon: 'contract',
  title: 'Linked records',
})

export const linkedRecordsValue: RecordGroupValue<typeof linkedRecordsSchema> =
  [
    {
      badge: { label: 'Signed', tone: 'success' },
      href: '#contract-2026',
      id: 'contract',
      text: 'Oct 2',
      title: 'Service agreement 2026',
    },
    {
      badge: { label: 'Overdue', tone: 'danger' },
      href: '#invoice-118',
      icon: 'charge',
      id: 'invoice',
      text: '$ 4,500',
      tone: 'danger',
      title: 'Invoice 118',
    },
    {
      actions: ['edit'],
      href: '#request-1042',
      icon: 'type',
      id: 'request',
      text: 'Oct 21',
      title: 'Document request',
    },
  ]

export const singleActionSchema = defineRecordGroup({
  actions: [{ icon: 'link', id: 'copy', label: 'Copy link' }],
  display: 'list',
  title: 'Linked records',
})

export const singleActionValue: RecordGroupValue<typeof singleActionSchema> = [
  { href: '#contract-2026', id: 'contract', title: 'Service agreement 2026' },
]

export const signatureSchema = defineRecordGroup({
  display: 'fields',
  fields: [
    { id: 'signing', kind: 'schedule', label: 'Signing' },
    { id: 'createdAt', kind: 'dateTime', label: 'Created' },
    { id: 'health', kind: 'badge', label: 'Health' },
    {
      countLabel: { one: '{count} reminder', other: '{count} reminders' },
      display: 'count',
      id: 'reminders',
      kind: 'tags',
      label: 'Reminders',
      options: [
        { label: '10 minutes before', value: '10' },
        { label: '30 minutes before', value: '30' },
      ],
    },
  ],
  title: 'Signature',
})

export const signatureValue: RecordGroupValue<typeof signatureSchema> = {
  createdAt: '2026-11-23T01:34:00.000Z',
  health: { label: 'On track', text: 'due in 2 weeks', tone: 'success' },
  reminders: ['10', '30'],
  signing: { day: '2026-11-30', endTime: '01:00', startTime: '00:00' },
}

/** Moves a group through a list of props, one per press of "Next step". */
export function RecordGroupSteps({
  steps,
}: Readonly<{ steps: readonly Omit<RecordGroupProps, 'title'>[] }>) {
  const [index, setIndex] = useState(0)
  const { children = <ContractRows />, ...step } = steps[index] ?? {}

  return (
    <div className="flex flex-col gap-2">
      <Button onClick={() => setIndex(index + 1)} variant="outline">
        Next step
      </Button>
      <RecordGroup title="Contract" {...step}>
        {children}
      </RecordGroup>
    </div>
  )
}

export const filterSortOptions = [
  { label: 'Closest', value: 'closest' },
  { label: 'Farthest', value: 'farthest' },
]

export function ComposedFilter({
  initialValues = {},
  onFilterValuesChange,
  onSortChange,
}: Readonly<{
  initialValues?: RecordGroupFilterValues
  onFilterValuesChange?: (values: RecordGroupFilterValues) => void
  onSortChange?: (value: string) => void
}>) {
  const [filterValues, setFilterValues] = useState(initialValues)
  const [sortValue, setSortValue] = useState('closest')

  return (
    <RecordGroupFilter
      clearLabel={enVocabularyLabels.viewSettings.clearFilters}
      filterLabel="Filters"
      filters={[
        {
          allLabel: 'All types',
          id: 'type',
          label: enVocabularyLabels.property.type,
          options: [
            { label: 'Invoice', value: 'invoice' },
            { label: 'Contract', value: 'contract' },
          ],
        },
      ]}
      filterValues={filterValues}
      label="Filter"
      onFilterValuesChange={(next) => {
        onFilterValuesChange?.(next)
        setFilterValues(next)
      }}
      onSortChange={(next) => {
        onSortChange?.(next)
        setSortValue(next)
      }}
      sortLabel="Sort"
      sortOptions={filterSortOptions}
      sortValue={sortValue}
    />
  )
}

export const stageOptions: PropertyOption[] = createVocabularyOptions(
  ['progress', 'hold', 'done'],
  defineStatusAppearance({
    done: 'done',
    hold: 'todo',
    progress: 'in-progress',
  }),
  {
    done: enVocabularyLabels.status.done,
    hold: 'On hold',
    progress: 'In progress',
  },
)

export function EditableRowsGroup() {
  const [name, setName] = useState<string | null>('Service agreement')
  const [stage, setStage] = useState<string | null>('progress')

  return (
    <RecordGroup title="Contract">
      <RecordGroupRow label="Name" leading={<HashIcon aria-hidden />}>
        <TextProperty
          ariaLabel="Name"
          editing="inline"
          onCommit={setName}
          value={name}
        />
      </RecordGroupRow>
      <RecordGroupRow label="Stage" leading={<ShapesIcon aria-hidden />}>
        <SelectProperty
          ariaLabel="Stage"
          onValueChange={setStage}
          options={stageOptions}
          value={stage}
        />
      </RecordGroupRow>
      <RecordGroupRow
        label="Next due"
        leading={<CalendarDotsIcon aria-hidden />}
      >
        <DateProperty readOnly value="2026-10-21" variant="plain" />
      </RecordGroupRow>
    </RecordGroup>
  )
}

export const longInstallmentTitle =
  'Installment 3 of the service agreement, renegotiated in September with the customer'

const installments = [
  { id: 'first', status: 'paid', title: 'Installment 1' },
  { id: 'second', status: 'scheduled', title: 'Installment 2' },
  { id: 'third', status: 'scheduled', title: longInstallmentTitle },
] as const

const installmentStatusOptions: readonly PropertyOption[] = [
  { label: 'Paid', value: 'paid' },
  { label: 'Scheduled', value: 'scheduled' },
]

export function SelectItemsGroup() {
  const [status, setStatus] = useState<Record<string, string | null>>(
    Object.fromEntries(installments.map(({ id, status }) => [id, status])),
  )

  return (
    <RecordGroup title="Installments">
      {installments.map(({ id, title }) => (
        <RecordGroupItem
          key={id}
          leading={<ReceiptIcon aria-hidden />}
          title={title}
        >
          <SelectProperty
            ariaLabel={`Status of ${title}`}
            onValueChange={(next) =>
              setStatus((current) => ({ ...current, [id]: next }))
            }
            options={installmentStatusOptions}
            value={status[id] ?? null}
            variant="plain"
          />
        </RecordGroupItem>
      ))}
    </RecordGroup>
  )
}

export function InputItemsGroup() {
  return (
    <RecordGroup title="Installments" variant="inset">
      {installments.map(({ id, title }) => (
        <RecordGroupItem
          key={id}
          leading={<ReceiptIcon aria-hidden />}
          title={title}
        >
          <Input
            aria-label={`Amount of ${title}`}
            className="w-28"
            defaultValue="1,200"
            inputMode="decimal"
            size="sm"
          />
        </RecordGroupItem>
      ))}
    </RecordGroup>
  )
}

export function LinkItemsGroup({
  onOpen,
}: Readonly<{ onOpen?: (id: string) => void }>) {
  return (
    <RecordGroup title="Installments">
      {installments.map(({ id, title }) => (
        <RecordGroupItem
          interactive
          key={id}
          leading={<ReceiptIcon aria-hidden />}
          title={
            <a
              className="rounded-sm outline-none focus-visible:ring-2 focus-visible:ring-ring"
              href={`#/installments/${id}`}
              onClick={(event) => {
                event.preventDefault()
                onOpen?.(id)
              }}
            >
              {title}
            </a>
          }
        >
          <RecordStatusBadge>{`Badge ${id}`}</RecordStatusBadge>
        </RecordGroupItem>
      ))}
    </RecordGroup>
  )
}

export function StatusBadgesGroup({
  variant,
}: Readonly<{ variant?: RecordGroupVariant }>) {
  return (
    <RecordGroup title={`Installments ${variant ?? ''}`} variant={variant}>
      <RecordGroupLink
        href="#/installments/first"
        leading={<ReceiptIcon aria-hidden />}
        meta={
          <RecordStatusBadge color="var(--success-foreground)">
            Paid
          </RecordStatusBadge>
        }
      >
        Installment 1
      </RecordGroupLink>
      <RecordGroupItem
        leading={<ReceiptIcon aria-hidden />}
        title="Installment 2"
      >
        <RecordStatusBadge>Scheduled</RecordStatusBadge>
      </RecordGroupItem>
    </RecordGroup>
  )
}

export function ControlledSubgroup() {
  const [open, setOpen] = useState(false)

  return (
    <div className="flex flex-col gap-2">
      <Button onClick={() => setOpen(true)} variant="outline">
        Open outside
      </Button>
      <RecordGroupSubgroup open={open} title="Fees">
        <ContractRows />
      </RecordGroupSubgroup>
    </div>
  )
}
