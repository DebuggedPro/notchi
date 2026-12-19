"use client";

import { motion } from "framer-motion";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import { BadgeMascot } from "@/components/Mascot";

function AppleIcon({ className = "" }: { className?: string }) {
  return (
    <svg className={className} width="14" height="17" viewBox="0 0 14 17" fill="currentColor">
      <path d="M13.5 12.566c-.324.75-.714 1.44-1.172 2.072-.625.864-1.136 1.462-1.53 1.794-.612.546-1.268.826-1.97.842-.504 0-1.112-.143-1.82-.432-.71-.288-1.362-.431-1.958-.431-.625 0-1.295.143-2.012.431-.718.29-1.296.44-1.737.455-.673.028-1.344-.26-2.013-.866-.427-.363-.96-.986-1.6-1.869-.686-.943-1.25-2.036-1.692-3.282C.666 9.887.5 8.57.5 7.293c0-1.47.318-2.738.953-3.8.5-.853 1.165-1.526 1.998-2.02.833-.494 1.733-.746 2.702-.762.535 0 1.236.166 2.108.49.869.327 1.427.493 1.67.493.182 0 .8-.194 1.848-.58.99-.358 1.826-.507 2.513-.448 1.857.15 3.252.882 4.18 2.2-1.66 1.007-2.482 2.416-2.466 4.223.015 1.407.525 2.579 1.527 3.51.455.432.962.766 1.527 1.002-.122.356-.252.697-.39 1.024zM10.372.166c0 1.103-.403 2.133-1.206 3.085-.969 1.132-2.14 1.786-3.412 1.683a3.432 3.432 0 01-.026-.418c0-1.059.461-2.192 1.28-3.118.408-.47.928-.86 1.56-1.17.63-.307 1.226-.476 1.788-.507.016.148.016.297.016.445z" />
    </svg>
  );
}

const releases = [
  {
    version: "0.1.1",
    date: "December 2026",
    latest: true,
    features: [
      "5-band audio equalizer with per-app saved curves",
      "Synced lyrics with syllable timing (Musixmatch fallback)",
      "Notchi Portal: direct local file transfer between iPhone and Mac",
      "Claude Code and Codex coding assistant activity in dashboard",
      "Battery notifications when charge falls below threshold",
      "Lock screen with Touch ID, password, and Face ID unlock",
    ],
    fixes: [
      "Improved notch bar animation smoothness",
      "Fixed media controls not updating for some apps",
      "Better handling of AirPods connection state",
    ],
  },
  {
    version: "0.1.0",
    date: "November 2026",
    latest: false,
    features: [
      "Initial release of Notchi",
      "Notch bar with current app, battery, and weather",
      "Expandable dashboard with media controls and timers",
      "Corner gestures for closing tabs, windows, and apps",
      "Volume and brightness HUD overlays",
      "Liquid Glass, Light, and Dark appearances",
      "Menu bar panel with settings and activities",
    ],
    fixes: [],
  },
];

export default function ChangelogPage() {
  return (
    <div className="relative">
      {/* Hero */}
      <section className="relative isolate overflow-hidden pt-[72px] bg-hero-gradient-short">
        <CloudLeft />
        <CloudRight />

        <div className="section-container relative z-10 pt-16 pb-24">
          <motion.div
            className="text-center max-w-3xl mx-auto"
            initial={{ opacity: 0, y: 30 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.6 }}
          >
            <div className="badge-frosted mb-8 inline-flex items-center gap-2">
              <BadgeMascot />
              <span>Changelog</span>
            </div>

            <h1 className="text-hero mb-6">
              What&apos;s new<br />in Notchi.
            </h1>

            <p className="text-body text-lg md:text-xl max-w-2xl mx-auto">
              All the features, fixes, and improvements in each release.
            </p>
          </motion.div>
        </div>
      </section>

      {/* Releases */}
      <section className="py-24 bg-white">
        <div className="section-container max-w-3xl">
          {releases.map((release, index) => (
            <motion.article
              key={release.version}
              className={`${index !== releases.length - 1 ? "mb-16 pb-16 border-b border-black/5" : ""}`}
              initial={{ opacity: 0, y: 30 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
            >
              <div className="flex items-center gap-4 mb-6">
                <h2 className="text-3xl font-bold text-[#1D1D1F]">v{release.version}</h2>
                {release.latest && (
                  <span className="badge-new">Latest</span>
                )}
              </div>
              <p className="text-[#86868B] text-sm mb-8">{release.date}</p>

              {release.features.length > 0 && (
                <div className="mb-8">
                  <h3 className="text-sm font-semibold text-[#1D1D1F] uppercase tracking-wide mb-4">
                    ✨ New Features
                  </h3>
                  <ul className="space-y-3">
                    {release.features.map((feature, i) => (
                      <li key={i} className="flex items-start gap-3 text-[#6E6E73]">
                        <span className="text-[#10B981] mt-1">+</span>
                        <span>{feature}</span>
                      </li>
                    ))}
                  </ul>
                </div>
              )}

              {release.fixes.length > 0 && (
                <div>
                  <h3 className="text-sm font-semibold text-[#1D1D1F] uppercase tracking-wide mb-4">
                    🐛 Bug Fixes
                  </h3>
                  <ul className="space-y-3">
                    {release.fixes.map((fix, i) => (
                      <li key={i} className="flex items-start gap-3 text-[#6E6E73]">
                        <span className="text-[#3B82F6] mt-1">•</span>
                        <span>{fix}</span>
                      </li>
                    ))}
                  </ul>
                </div>
              )}

              {release.latest && (
                <div className="mt-8">
                  <a
                    href="https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-macOS.zip"
                    className="btn-blue inline-flex"
                  >
                    <AppleIcon className="w-4 h-5 shrink-0" />
                    Download v{release.version}
                  </a>
                </div>
              )}
            </motion.article>
          ))}
        </div>
      </section>

      {/* CTA */}
      <section className="py-24 bg-[#F8F8FA]">
        <div className="section-container text-center">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-section-title mb-6">
              Stay up to date
            </h2>
            <p className="text-body mb-8 max-w-lg mx-auto">
              Star the GitHub repo to get notified about new releases.
            </p>
            <a
              href="https://github.com/DebuggedPro/notchi"
              target="_blank"
              rel="noopener noreferrer"
              className="btn-white inline-flex"
            >
              <svg className="w-5 h-5" fill="currentColor" viewBox="0 0 24 24">
                <path d="M12 0c-6.626 0-12 5.373-12 12 0 5.302 3.438 9.8 8.207 11.387.599.111.793-.261.793-.577v-2.234c-3.338.726-4.033-1.416-4.033-1.416-.546-1.387-1.333-1.756-1.333-1.756-1.089-.745.083-.729.083-.729 1.205.084 1.839 1.237 1.839 1.237 1.07 1.834 2.807 1.304 3.492.997.107-.775.418-1.305.762-1.604-2.665-.305-5.467-1.334-5.467-5.931 0-1.311.469-2.381 1.236-3.221-.124-.303-.535-1.524.117-3.176 0 0 1.008-.322 3.301 1.23.957-.266 1.983-.399 3.003-.404 1.02.005 2.047.138 3.006.404 2.291-1.552 3.297-1.23 3.297-1.23.653 1.653.242 2.874.118 3.176.77.84 1.235 1.911 1.235 3.221 0 4.609-2.807 5.624-5.479 5.921.43.372.823 1.102.823 2.222v3.293c0 .319.192.694.801.576 4.765-1.589 8.199-6.086 8.199-11.386 0-6.627-5.373-12-12-12z" />
              </svg>
              Star on GitHub
            </a>
          </motion.div>
        </div>
      </section>
    </div>
  );
}
