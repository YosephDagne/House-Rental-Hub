import { Request, Response, NextFunction } from "express";
import multer from "multer";
import { AppError, ValidationError } from "../utils/errors";
import { logger } from "../utils/logger";

export function errorHandler(
  err: any,
  req: Request,
  res: Response,
  _next: NextFunction,
): void {
  // Multer upload errors (oversize file, unexpected field)
  if (err instanceof multer.MulterError) {
    const msg =
      err.code === "LIMIT_FILE_SIZE"
        ? "Uploaded file exceeds the maximum allowed size limit."
        : `Upload error: ${err.message}`;
    res.status(400).json({
      success: false,
      message: msg,
      errors: [err.code],
    });
    return;
  }

  // Mongoose validation errors
  if (err.name === "ValidationError" && err.errors) {
    const errors = Object.values(err.errors).map((e: any) => e.message);
    res.status(400).json({
      success: false,
      message: "Validation failed",
      errors,
    });
    return;
  }

  // Mongoose duplicate key
  if (err.code === 11000) {
    const field = Object.keys(err.keyPattern || {})[0] || "field";
    res.status(409).json({
      success: false,
      message: `A record with this ${field} already exists.`,
      errors: [`Duplicate ${field}`],
    });
    return;
  }

  // Mongoose CastError (invalid ObjectId)
  if (err.name === "CastError") {
    res.status(400).json({
      success: false,
      message: "Invalid ID format.",
      errors: ["Invalid ObjectId"],
    });
    return;
  }

  // JWT errors
  if (err.name === "JsonWebTokenError") {
    res.status(401).json({ success: false, message: "Invalid token." });
    return;
  }
  if (err.name === "TokenExpiredError") {
    res.status(401).json({ success: false, message: "Token has expired." });
    return;
  }

  // Custom ValidationError with errors array
  if (err instanceof ValidationError) {
    res.status(400).json({
      success: false,
      message: err.message,
      errors: err.errors,
    });
    return;
  }

  // Custom AppError (operational)
  if (err instanceof AppError) {
    res.status(err.statusCode).json({
      success: false,
      message: err.message,
      requestId: req.requestId,
    });
    return;
  }

  // Legacy plain-object errors (backward compat)
  if (err.statusCode && err.message && !err.stack) {
    res.status(err.statusCode).json({
      success: false,
      message: err.message,
      ...(err.errors ? { errors: err.errors } : {}),
    });
    return;
  }

  // Unknown/unexpected errors
  logger.error("request_failed", err, { requestId: req.requestId });

  res.status(500).json({
    success: false,
    message: "Internal server error",
    requestId: req.requestId,
    ...(process.env.NODE_ENV === "development" && { stack: err.stack }),
  });
}
