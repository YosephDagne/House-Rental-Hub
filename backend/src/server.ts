import app from "./app";
import { config } from "./config/env";
import { db } from "./config/database";
import { seedLocations } from "./seeds/locations.seed";
import { seedAmenities } from "./models/amenity.model";
import { PropertyModel } from "./models/property.model";
import { propertyService } from "./services/property.service";

async function ensureListingSearchIndex(): Promise<void> {
  const collection = PropertyModel.collection;
  const indexes = await collection
    .indexes()
    .catch((error: { code?: number }) => {
      if (error.code === 26) return [];
      throw error;
    });
  const searchFields = [
    "title",
    "description",
    "location.city",
    "location.subCity",
    "location.neighborhood",
    "location.specificArea",
    "location.landmark",
  ];
  const currentIndex = indexes.find(
    (index) =>
      index.name === "property_search_text" &&
      searchFields.every((field) => index.key[field] === "text"),
  );

  for (const index of indexes) {
    if (
      index.name !== "_id_" &&
      Object.values(index.key).includes("text") &&
      index.name !== currentIndex?.name
    ) {
      await collection.dropIndex(index.name!);
    }
  }

  if (!currentIndex) {
    await collection.createIndex(
      Object.fromEntries(searchFields.map((field) => [field, "text"])),
      { name: "property_search_text" },
    );
  }
}

async function bootstrap() {
  try {
    // 1. Connect to MongoDB
    await db.init();

    // 2. Run reference data seeds (idempotent — skip if already seeded)
    await seedLocations();
    await seedAmenities();
    await ensureListingSearchIndex();
    const mappedListings = await propertyService.backfillLegacyMapPoints();
    if (mappedListings > 0) {
      console.log(
        `Added map coordinates to ${mappedListings} existing listings.`,
      );
    }

    if (config.features.enableBackgroundJobs) {
      const lifecycleInterval = setInterval(
        () => {
          propertyService.processListingLifecycle().catch((error) => {
            console.error("Listing lifecycle sweep failed:", error);
          });
        },
        24 * 60 * 60 * 1000,
      );
      lifecycleInterval.unref();
      await propertyService.processListingLifecycle();
    } else {
      console.log("Background lifecycle jobs disabled on this replica.");
    }

    // 3. Start HTTP server
    app.listen(config.port, "0.0.0.0", () => {
      console.log("====================================================");
      console.log("  🏢 BETORA Backend Server Running");
      console.log(`  🌐 Local:            http://localhost:${config.port}`);
      console.log(`  📱 Mobile Emulator:  http://10.0.2.2:${config.port}`);
      console.log(`  ⚙️  Environment:      ${config.nodeEnv}`);
      console.log("====================================================");
    });
  } catch (error) {
    console.error("✗ Fatal error starting server:", error);
    process.exit(1);
  }
}

// Handle unhandled rejections gracefully
process.on("unhandledRejection", (reason) => {
  console.error("✗ Unhandled Rejection:", reason);
  process.exit(1);
});

process.on("uncaughtException", (err) => {
  console.error("✗ Uncaught Exception:", err);
  process.exit(1);
});

bootstrap();
