export const sum = (amounts: number[]): number => amounts.reduce((total, amount) => total + amount, 0)
export const money = (value: number): string => `R$ ${value.toFixed(2)}`
export const escapeHtml = (text: string): string =>
  text.replace(/[&<>"']/g, (character) => `&#${character.charCodeAt(0)};`)
