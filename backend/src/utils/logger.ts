type LogFields = Record<string, unknown>;

const isProduction = process.env.NODE_ENV === "production";

function write(
  level: "info" | "error",
  event: string,
  fields: LogFields = {},
): void {
  const entry = {
    timestamp: new Date().toISOString(),
    level,
    event,
    ...fields,
  };

  const output = JSON.stringify(entry);
  if (level === "error") {
    console.error(output);
  } else {
    console.log(
      isProduction
        ? output
        : `[${entry.timestamp}] ${event} ${JSON.stringify(fields)}`,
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
