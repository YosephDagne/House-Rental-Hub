import { Request, Response, NextFunction } from "express";

const DANGEROUS_KEYS = new Set(["__proto__", "constructor", "prototype"]);

function sanitizeValue(value: unknown): unknown {
  if (Array.isArray(value)) {
    return value.map(sanitizeValue);
  }
  if (value && typeof value === "object") {
    const clean: Record<string, unknown> = {};
    for (const [key, val] of Object.entries(value as Record<string, unknown>)) {
      // Block MongoDB query operators ($gt, $ne, $where, ...) and prototype pollution keys
      if (key.startsWith("$") || key.includes(".") || DANGEROUS_KEYS.has(key)) {
        continue;
      }
      clean[key] = sanitizeValue(val);
    }
    return clean;
  }
  return value;
}

function sanitizeQuery(
  query: Record<string, unknown>,
): Record<string, unknown> {
  const clean: Record<string, unknown> = {};
  for (const [key, val] of Object.entries(query)) {
    if (key.startsWith("$") || key.includes(".") || DANGEROUS_KEYS.has(key)) {
      continue;
    }
    // Nested objects in req.query typically come from Express qs syntax like ?city[$ne]=x.
    // Drop them after sanitizing if they become empty (or contain operator keys) so string handlers never receive {}.
    if (val && typeof val === "object" && !Array.isArray(val)) {
      const sanitizedObj = sanitizeValue(val) as Record<string, unknown>;
      if (Object.keys(sanitizedObj).length === 0) {
        continue;
      }
      clean[key] = sanitizedObj;
      continue;
    }
    clean[key] = sanitizeValue(val);
  }
  return clean;
}

/**
 * Strips NoSQL operator keys ($..., dotted paths) and prototype-pollution keys
 * from incoming JSON/form bodies and query parameters without extra dependencies.
 */
export function sanitizeRequest(
  req: Request,
  _res: Response,
  next: NextFunction,
): void {
  if (req.body && typeof req.body === "object") {
    req.body = sanitizeValue(req.body);
  }
  if (req.query && typeof req.query === "object") {
    req.query = sanitizeQuery(
      req.query as Record<string, unknown>,
    ) as Request["query"];
  }
  next();
}
