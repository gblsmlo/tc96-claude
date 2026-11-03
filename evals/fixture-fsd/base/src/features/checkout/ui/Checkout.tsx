// fsd-allow FSD-IMP-02: checkout reuses the add-to-cart button until the cart entity exists (ADR-0007)
import { AddToCartButton } from '@/features/add-to-cart'
export function Checkout() { return <AddToCartButton /> }
