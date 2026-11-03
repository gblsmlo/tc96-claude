import { AddToCartButton } from '@/features/add-to-cart'
import { ProductCard } from '@/entities/product/ui/ProductCard'
import { Header } from '@/widgets/header'
import { client } from '@/shared'
import { Button } from '@/shared/ui/Button'
import { formatDate } from '@/shared/lib/format-date'
export function HomePage() { return <main><Header /><ProductCard /><AddToCartButton /><Button />{formatDate(new Date())}{String(client)}</main> }
