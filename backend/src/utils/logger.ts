type LogFields = Record<string, unknown>;

const isProduction = process.env.NODE_ENV === "production";

const SENSITIVE_LOG_KEYS = new Set([
  "password",
  "passwordhash",
  "token",
  "accesstoken",
  "refreshtoken",
  "authorization",
  "cookie",
  "set-cookie",
  "otp",
  "otpcode",
  "secret",
  "apisecret",
]);

function redactLogFields(fields: LogFields): LogFields {
  const safe: LogFields = {};
  for (const [key, value] of Object.entries(fields)) {
    if (SENSITIVE_LOG_KEYS.has(key.toLowerCase())) {
      safe[key] = "[REDACTED]";
    } else if (value && typeof value === "object" && !Array.isArray(value)) {
      safe[key] = redactLogFields(value as LogFields);
    } else {
      safe[key] = value;
    }
  }
  return safe;
}

function write(
  level: "info" | "error",
  event: string,
  fields: LogFields = {},
): void {
  const sanitizedFields = redactLogFields(fields);
  const entry = {
    timestamp: new Date().toISOString(),
    level,
    event,
    ...sanitizedFields,
  };

  const output = JSON.stringify(entry);
  if (level === "error") {
    console.error(output);
  } else {
    console.log(
      isProduction
        ? output
        : `[${entry.timestamp}] ${event} ${JSON.stringify(sanitizedFields)}`,
    );
  }
}

export const logger = {
  info(event: string, fields?: LogFields): void {
    write("info", event, fields);
  },
  error(event: string, error: unknown, fields: LogFields = {}): void {
    const details =
      error instanceof Error
        ? {
            errorName: error.name,
            ...(!isProduction
              ? { errorMessage: error.message, stack: error.stack }
              : {}),
          }
        : { errorName: "UnknownError" };
    write("error", event, { ...fields, ...details });
  },
};
