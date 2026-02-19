import { defineCloudflareConfig } from "@opennextjs/cloudflare";

export default defineCloudflareConfig({
    // Uncomment to enable ISR caching with Cloudflare R2:
    // import r2IncrementalCache from "@opennextjs/cloudflare/overrides/incremental-cache/r2-incremental-cache";
    // incrementalCache: r2IncrementalCache,
});
