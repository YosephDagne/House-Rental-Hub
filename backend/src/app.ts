import express, { Application, Request, Response, NextFunction } from "express";
import path from "path";
import cors from "cors";
import helmet from "helmet";
import { config } from "./config/env";
import routes from "./routes";
import { errorHandler } from "./middleware/error.middleware";
import { apiLimiter } from "./middleware/rate-limit.middleware";
import { requestContextMiddleware } from "./middleware/request-context.middleware";
import { sanitizeRequest } from "./middleware/sanitize.middleware";

const app: Application = express();

app.disable("x-powered-by");

// Trust reverse proxy headers (Nginx, Render, Railway, Cloudflare) for rate limiting & IP logging
app.set("trust proxy", 1);
app.use(requestContextMiddleware);

// ─── Security Headers (Helmet) ───────────────────────────────────────────────
app.use(
  helmet({
    crossOriginResourcePolicy: { policy: "cross-origin" },
  }),
);

// ─── CORS ────────────────────────────────────────────────────────────────────
const isWildcardCors = config.corsOrigin.trim() === "*";
const allowedOrigins = isWildcardCors
  ? "*"
  : config.corsOrigin
      .split(",")
      .map((o) => o.trim())
      .filter(Boolean);

app.use(
  cors({
    origin: allowedOrigins,
    credentials: !isWildcardCors,
    methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
    allowedHeaders: ["Content-Type", "Authorization"],
  }),
);

// ─── Body Parsing (with size limits) & Input Sanitization ────────────────────
app.use(express.json({ limit: "2mb" }));
app.use(express.urlencoded({ extended: true, limit: "2mb" }));
app.use(sanitizeRequest);

// Security cache headers for sensitive vs public reference routes
app.use(["/api/admin", "/api/v1/admin", "/api/auth", "/api/v1/auth"], (_req, res, next) => {
  res.setHeader("Cache-Control", "no-store");
  next();
});
app.use(["/api/locations", "/api/v1/locations", "/api/settings/about", "/api/v1/settings/about"], (req, res, next) => {
  if (req.method === "GET") {
    res.setHeader("Cache-Control", "public, max-age=60, stale-while-revalidate=120");
  }
  next();
});

// Serve locally stored dev uploads when Cloudinary is not configured
if (!config.isProduction) {
  app.use("/uploads", express.static(path.resolve(__dirname, "../uploads")));
}

// ─── General API Rate Limiter ─────────────────────────────────────────────────
app.use("/api", apiLimiter);

// ─── Welcome / Root Route ─────────────────────────────────────────────────────
app.get("/", (_req: Request, res: Response) => {
  res.json({
    name: "BETORA REST API",
    description:
      "Backend services for BETORA — Ethiopian property sale & rental marketplace",
    version: "2.0.0",
    endpoints: {
      auth: "/api/v1/auth",
      properties: "/api/v1/properties",
      favorites: "/api/v1/favorites",
      inquiries: "/api/v1/inquiries",
      notifications: "/api/v1/notifications",
      locations: "/api/v1/locations",
      admin: "/api/v1/admin",
      upload: "/api/v1/upload",
      health: "/api/v1/health",
    },
  });
});

// ─── API Routes ───────────────────────────────────────────────────────────────
// Keep the unversioned mount during migration so existing mobile clients continue to work.
app.use("/api/v1", routes);
app.use("/api", routes);

// ─── 404 Not Found ────────────────────────────────────────────────────────────
app.use((req: Request, res: Response) => {
  res.status(404).json({
    success: false,
    message: `Resource not found: ${req.method} ${req.originalUrl}`,
  });
});

// ─── Global Error Handler ─────────────────────────────────────────────────────
app.use(errorHandler);

export default app;
