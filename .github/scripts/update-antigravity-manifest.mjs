import { readFileSync, writeFileSync } from "node:fs";

const manifestUrl =
  "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests";
const platforms = ["darwin_arm64", "linux_arm64_musl", "linux_amd64_musl"];
const manifestPath = new URL("../../antigravity/manifest.json", import.meta.url);

const hexToSri = (sha512) => `sha512-${Buffer.from(sha512, "hex").toString("base64")}`;

const releases = await Promise.all(
  platforms.map(async (platform) => {
    const response = await fetch(`${manifestUrl}/${platform}.json`);
    if (!response.ok) {
      throw new Error(`Failed to fetch the ${platform} manifest: HTTP ${response.status}`);
    }

    const manifest = await response.json();
    if (!manifest.version || !manifest.url || !/^[0-9a-fA-F]{128}$/.test(manifest.sha512 ?? "")) {
      throw new Error(`The ${platform} manifest is incomplete`);
    }
    return [platform, manifest];
  }),
);

const versions = new Set(releases.map(([, manifest]) => manifest.version));
if (versions.size !== 1) {
  throw new Error(`Antigravity published mismatched versions: ${[...versions].join(", ")}`);
}

const version = releases[0][1].version;
const next = {
  version,
  platforms: Object.fromEntries(
    releases.map(([platform, manifest]) => [
      platform,
      {
        url: manifest.url,
        hash: hexToSri(manifest.sha512),
      },
    ]),
  ),
};

const current = JSON.parse(readFileSync(manifestPath, "utf8"));
if (JSON.stringify(current) === JSON.stringify(next)) {
  console.log(`antigravity is already current at ${version}.`);
} else {
  writeFileSync(manifestPath, `${JSON.stringify(next, null, 2)}\n`);
  console.log(
    current.version === version
      ? `Updating antigravity release metadata at ${version}.`
      : `Updating antigravity from ${current.version} to ${version}.`,
  );
}
