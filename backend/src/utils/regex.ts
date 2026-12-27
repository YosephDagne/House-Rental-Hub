/**
 * Escape special regular expression characters from user input
 * before using it in MongoDB $regex filters to prevent ReDoS / injection.
 */
export function escapeRegex(value: string): string {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}
