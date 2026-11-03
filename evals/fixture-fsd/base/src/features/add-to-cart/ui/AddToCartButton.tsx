import { addToCart } from '../model/cart'
import { ProductCard } from '@/entities/product'
import { Button } from '@/shared/ui'
export function AddToCartButton() { return <Button onClick={addToCart}><ProductCard /></Button> }
