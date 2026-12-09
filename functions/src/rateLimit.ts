export const hourMs = 60 * 60 * 1000;
export const anonymousHourlyLimit = 5;
export const signedInHourlyLimit = 20;

export type RateWindow = {
  windowStartMs: number;
  count: number;
};

export function rateLimitFor(anonymous: boolean): number {
  return anonymous ? anonymousHourlyLimit : signedInHourlyLimit;
}

/** Cache hits never call this. A denied call leaves the window unchanged. */
export function consumeRate(
  previous: RateWindow | null,
  nowMs: number,
  limit: number,
): { allowed: boolean; state: RateWindow } {
  const fresh = previous == null || nowMs - previous.windowStartMs >= hourMs;
  const windowStartMs = fresh ? nowMs : previous.windowStartMs;
  const count = fresh ? 0 : previous.count;
  if (count >= limit) {
    return { allowed: false, state: { windowStartMs, count } };
  }
  return { allowed: true, state: { windowStartMs, count: count + 1 } };
}
