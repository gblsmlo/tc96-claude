import { useUser } from '@/entities/user'
export function ProfilePage() { return <p>{useUser().name}</p> }
