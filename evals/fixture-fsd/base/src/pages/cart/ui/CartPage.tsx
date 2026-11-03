import { HomePage } from '@/pages/home'
import { AddToCartButton } from '@/features/add-to-cart'
import { Checkout } from '@/features/checkout'
import { Button } from '@/shared/ui'
export function CartPage() { return <section><HomePage /><AddToCartButton /><Checkout /><Button /></section> }
