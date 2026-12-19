"use client";

import { motion } from "framer-motion";

const releases = [
  {
    version: "0.1.1",
    date: "December 2026",
    latest: true,
    changes: [
      {
        type: "feature",
        items: [
          "Corner Gestures: close tabs, windows, and apps with trackpad or mouse gestures",
          "Customizable action per corner with adjustable zone size and swipe threshold",
          "Notchi Portal: direct local file transfer between iPhone and Mac over Wi-Fi",
          "QR code pairing with notchi:// URL scheme",
          "SHA-256 duplicate prevention for received files",
          "Per-app 5-band equalizer with saved curves",
          "Lock screen overlay with Face Unlock using Mac camera",
        ],
      },
      {
        type: "improvement",
        items: [
          "Refined notch bar design that joins flush with the hardware notch",
          "Smoother animations and spring physics throughout",
          "Better AirPods battery detection",
        ],
      },
      {
        type: "fix",
        items: [
          "Fixed issue where notch bar could appear on external displays",
          "Improved reliability of media source detection",
        ],
      },
    ],
  },
  {
    version: "0.1.0",
    date: "December 2026",
    latest: false,
    changes: [
      {
        type: "feature",
        items: [
          "Initial release of Notchi for macOS",
          "Notch bar that expands into a live dashboard",
          "Now Playing with Apple Music and Spotify support",
          "Quick timers: +1m, +5m, +15m with haptic feedback",
          "Battery, Weather, and Focus status display",
          "AirPods status and listening mode Shortcut support",
          "Volume and brightness HUD overlays",
          "Settings with search and multiple pages",
          "Liquid Glass, Light, and Dark appearances",
        ],
      },
    ],
  },
];

export default function ChangelogPage() {
  return (
    <div className="relative">
      {/* Hero */}
      <section className="bg-gradient-sky pt-24 pb-16">
        <div className="max-w-6xl mx-auto px-6">
          <motion.div
            className="text-center max-w-2xl mx-auto"
            initial={{ opacity: 0, y: 20 }}
            animate={{ opacity: 1, y: 0 }}
          >
            <h1 className="text-display text-4xl md:text-5xl text-[var(--color-text-primary)] mb-4">
              Changelog
            </h1>
            <p className="text-body text-lg">
              New features, improvements, and fixes.
            </p>
          </motion.div>
        </div>
      </section>

      {/* Releases */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-3xl mx-auto px-6">
          {releases.map((release, index) => (
            <motion.div
              key={release.version}
              className={`${index !== releases.length - 1 ? "mb-16 pb-16 border-b border-[var(--color-border)]" : ""}`}
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true, margin: "-100px" }}
            >
              {/* Version header */}
              <div className="flex items-center gap-4 mb-6">
                <h2 className="text-display text-2xl text-[var(--color-text-primary)]">
                  Notchi {release.version}
                </h2>
                {release.latest && (
                  <span className="badge badge-new">Latest</span>
                )}
              </div>
              <p className="text-[var(--color-text-tertiary)] text-sm mb-8">
                {release.date}
              </p>

              {/* Changes */}
              {release.changes.map((group) => (
                <div key={group.type} className="mb-6 last:mb-0">
                  <h3 className="text-[var(--color-text-primary)] font-semibold mb-3 capitalize flex items-center gap-2">
                    {group.type === "feature" && <span className="text-green-500">✦</span>}
                    {group.type === "improvement" && <span className="text-blue-500">↑</span>}
                    {group.type === "fix" && <span className="text-orange-500">✓</span>}
                    {group.type === "feature" && "New features"}
                    {group.type === "improvement" && "Improvements"}
                    {group.type === "fix" && "Bug fixes"}
                  </h3>
                  <ul className="space-y-2">
                    {group.items.map((item, i) => (
                      <li key={i} className="flex items-start gap-3 text-[var(--color-text-secondary)]">
                        <span className="text-[var(--color-text-tertiary)] mt-1.5">•</span>
                        <span>{item}</span>
                      </li>
                    ))}
                  </ul>
                </div>
              ))}
            </motion.div>
          ))}
        </div>
      </section>

      {/* Download CTA */}
      <section className="py-16 bg-[var(--color-bg-secondary)]">
        <div className="max-w-3xl mx-auto px-6 text-center">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-[var(--color-text-secondary)] mb-4">
              Don&apos;t have Notchi yet?
            </p>
            <a
              href="https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-macOS.zip"
              className="btn-primary inline-flex"
            >
              Download v0.1.1
            </a>
          </motion.div>
        </div>
      </section>
    </div>
  );
}
