import { like } from '@/features/like-post/model/like'
export const formatDate = (d: Date) => (like(), d.toISOString())
