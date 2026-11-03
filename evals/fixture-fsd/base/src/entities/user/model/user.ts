import type { CartProduct } from '@/entities/product/@x/cart'
import type { Order } from '@/entities/order'
export const useUser = () => ({ name: 'Ana', cart: [] as CartProduct[], orders: [] as Order[] })
