import mongoose from "mongoose";
import { config } from "./env";
import { logger } from "../utils/logger";

/**
 * Thin database connection manager — handles pooled connect/disconnect
 * and connection lifecycle logging.
 */
class Database {
  private listenersAttached = false;

  async connect(): Promise<void> {
    const uri = config.mongodbUri;
    try {
      mongoose.set("strictQuery", true);

      if (!this.listenersAttached) {
        this.listenersAttached = true;
        mongoose.connection.on("error", (err) => {
          logger.error("mongodb_error", err);
        });
        mongoose.connection.on("disconnected", () => {
          logger.info("mongodb_disconnected");
        });
        mongoose.connection.on("reconnected", () => {
          logger.info("mongodb_reconnected");
        });
      }

      await mongoose.connect(uri, {
        serverSelectionTimeoutMS: 10000,
        connectTimeoutMS: 10000,
        socketTimeoutMS: 45000,
        maxPoolSize: 20,
        minPoolSize: 2,
        maxIdleTimeMS: 30000,
      });
      console.log("✓ Connected to MongoDB.");
      await this.ensureUserIndexes();
    } catch (error) {
      console.error("✗ Failed connecting to MongoDB:", error);
      throw error;
    }
  }

  /**
   * Ensure the legacy non-sparse unique `email_1` index does not block
   * multiple phone-only registrations that omit an email address.
   */
  private async ensureUserIndexes(): Promise<void> {
    try {
      const db = mongoose.connection.db;
      if (!db) return;
      const collection = db.collection("users");
      const exists = await db.listCollections({ name: "users" }).hasNext();
      if (!exists) return;

      const indexes = await collection.indexes();
      const emailIdx = indexes.find((idx) => idx.name === "email_1");
      if (emailIdx && emailIdx.unique && !emailIdx.sparse) {
        await collection.dropIndex("email_1");
        console.log("✓ Dropped legacy non-sparse users.email_1 index");
      }
      await collection.createIndex(
        { email: 1 },
        { unique: true, sparse: true, name: "email_1" },
      );
    } catch (err) {
      console.warn("Index check warning:", (err as Error).message);
    }
  }

  /** Alias kept for backward compatibility */
  async init(): Promise<void> {
    await this.connect();
  }

  async disconnect(): Promise<void> {
    await mongoose.disconnect();
    console.log("✓ Disconnected from MongoDB.");
  }
}

export const db = new Database();
