// Capacitor 9 publishes its Swift package from the main ionic-team/capacitor repo
// (official plugins already depend on it), but the CLI still writes the old
// capacitor-swift-pm URL, which has no 9.x tags. Rewrite it after every `cap sync`.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';

const file = 'ios/App/CapApp-SPM/Package.swift';
if (existsSync(file)) {
  const require = createRequire(import.meta.url);
  const { version } = require('@capacitor/ios/package.json');
  let s = readFileSync(file, 'utf8');
  s = s
    .replace(
      /\.package\(url: "https:\/\/github\.com\/ionic-team\/capacitor-swift-pm\.git", exact: "[^"]+"\)/,
      `.package(url: "https://github.com/ionic-team/capacitor.git", exact: "${version}")`,
    )
    .replaceAll('package: "capacitor-swift-pm"', 'package: "capacitor"')
    // Capacitor 9 packages require iOS 16
    .replace(/platforms: \[\.iOS\(\.v1[0-5]\)\]/, 'platforms: [.iOS(.v16)]');
  writeFileSync(file, s);
  console.log(`[fix-ios-spm] Capacitor SPM dependency -> ionic-team/capacitor@${version}`);
}
