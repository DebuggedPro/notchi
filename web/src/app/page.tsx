"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import Link from "next/link";
import NotchDemo from "@/components/NotchDemo";
import CornerGesturesDemo from "@/components/CornerGesturesDemo";
import PortalDemo from "@/components/PortalDemo";
import FeatureSection, { FeatureCard, FeatureGrid } from "@/components/FeatureSection";
import FAQ from "@/components/FAQ";
import { NotchScreenshotPair, SettingsScreenshot } from "@/components/ScreenshotFrame";
import { NotchiSymbol } from "@/components/NotchiLogo";

export default function Home() {
  return (
    <div className="relative">
      {/* Hero Section - Atmospheric sky gradient */}
      <section className="relative min-h-screen bg-gradient-sky overflow-hidden">
        {/* Atmospheric glow */}
        <div className="absolute inset-0 pointer-events-none">
          <div className="absolute top-20 left-1/2 -translate-x-1/2 w-[800px] h-[400px] bg-blue-200/30 dark:bg-blue-500/10 rounded-full blur-[100px]" />
        </div>

        <div className="relative max-w-6xl mx-auto px-6 pt-32 pb-20">
          <motion.div
            className="text-center max-w-3xl mx-auto"
            initial={{ opacity: 0, y: 30 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.6 }}
          >
            <motion.span
              className="badge mb-6 inline-flex"
              initial={{ opacity: 0, scale: 0.9 }}
              animate={{ opacity: 1, scale: 1 }}
              transition={{ delay: 0.2 }}
            >
              v0.1.1 now available
            </motion.span>

            <h1 className="text-display text-4xl sm:text-5xl md:text-6xl text-[var(--color-text-primary)] mb-6">
              Your notch, finally alive.
            </h1>

            <p className="text-body text-lg md:text-xl max-w-2xl mx-auto mb-8">
              Notchi transforms the MacBook notch into a live dashboard with media controls, timers, battery status, and powerful corner gestures.
            </p>

            <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
              <Link href="#download" className="btn-primary">
                Download Free
              </Link>
              <a
                href="https://github.com/DebuggedPro/notchi"
                target="_blank"
                rel="noopener noreferrer"
                className="btn-secondary"
              >
                View on GitHub
              </a>
            </div>
          </motion.div>

          {/* Interactive Notch Demo */}
          <motion.div
            className="mt-16"
            initial={{ opacity: 0, y: 50 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.6, delay: 0.3 }}
          >
            <NotchDemo />
          </motion.div>
        </div>
      </section>

      {/* Real Notch Screenshots - Prominently displayed */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-6xl mx-auto px-6">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-12"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-3xl md:text-4xl text-[var(--color-text-primary)] mb-4">
              The real Notchi in action
            </h2>
            <p className="text-body">
              See exactly what ships. The notch bar blends seamlessly with your MacBook&apos;s camera cutout.
            </p>
          </motion.div>

          <NotchScreenshotPair
            collapsedSrc="/screenshots/notchi-notch-collapsed.png"
            expandedSrc="/screenshots/notchi-notch-expanded.png"
          />
        </div>
      </section>

      {/* Features Introduction */}
      <section className="py-24 bg-[var(--color-bg-secondary)]">
        <div className="max-w-6xl mx-auto px-6">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-3xl md:text-4xl text-[var(--color-text-primary)] mb-4">
              Everything in your notch
            </h2>
            <p className="text-body">
              A unified dashboard that keeps you informed without taking over your screen. Hover to expand, click outside to collapse.
            </p>
          </motion.div>

          <FeatureGrid>
            <FeatureCard
              icon="🎵"
              title="Now Playing & Lyrics"
              description="Full media controls with Apple Music and Spotify. View synced lyrics with syllable timing."
            />
            <FeatureCard
              icon="⏱️"
              title="Quick Timers"
              description="Start countdown timers with one click. +1m, +5m, +15m buttons right in the dashboard."
            />
            <FeatureCard
              icon="🔋"
              title="Battery & Power"
              description="Live battery percentage, charging status, and Low Power Mode indicators."
            />
            <FeatureCard
              icon="🌤️"
              title="Weather & Focus"
              description="Current weather from Open-Meteo. See your Focus status and toggle it instantly."
            />
            <FeatureCard
              icon="🎧"
              title="AirPods Status"
              description="See AirPods name and battery. Run your preferred listening mode Shortcut."
            />
            <FeatureCard
              icon="🤖"
              title="Coding Assistant"
              description="Claude Code and Codex activity and token counts from local files."
            />
          </FeatureGrid>
        </div>
      </section>

      {/* Feature 1: Corner Gestures with Real Screenshot */}
      <section className="py-24 bg-[var(--color-bg-warm)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="grid lg:grid-cols-2 gap-12 items-center mb-16">
            <motion.div
              initial={{ opacity: 0, x: -20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">01</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Corner Gestures
              </h2>
              <p className="text-body mb-6">
                Close tabs, windows, and apps with a simple gesture. Move your pointer to any corner and swipe, middle-click, or Option-click. Safe quitting that respects unsaved changes.
              </p>
              <div className="grid grid-cols-2 gap-3">
                {[
                  { corner: "Top-Left", action: "Close Tab", key: "⌘W" },
                  { corner: "Top-Right", action: "Close Window", key: "" },
                  { corner: "Bottom-Left", action: "Quit App", key: "Graceful" },
                  { corner: "Bottom-Right", action: "Dismiss", key: "Dialog" },
                ].map((item) => (
                  <div key={item.corner} className="card p-3 text-center">
                    <p className="text-[var(--color-text-tertiary)] text-xs mb-0.5">{item.corner}</p>
                    <p className="text-[var(--color-text-primary)] font-medium text-sm">{item.action}</p>
                  </div>
                ))}
              </div>
            </motion.div>

            <motion.div
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <CornerGesturesDemo />
            </motion.div>
          </div>

          {/* Real Gestures Settings Screenshot */}
          <SettingsScreenshot
            src="/screenshots/notchi-settings-gestures.png"
            alt="Notchi Corner Gestures settings"
            title="Gestures Settings"
            description="Configure trigger methods, corner zone size, and choose custom actions for each corner."
          />
        </div>
      </section>

      {/* Feature 2: Notchi Portal */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-6xl mx-auto px-6">
          <FeatureSection
            number="02"
            title="Notchi Portal"
            description="Direct local transfer between your iPhone and Mac. Photos, videos, and files over Wi-Fi or peer-to-peer using Bonjour discovery. Nothing uploaded to any cloud."
            reverse
          >
            <PortalDemo />
          </FeatureSection>
        </div>
      </section>

      {/* Feature 3: Media & EQ with Real Screenshot */}
      <section className="py-24 bg-[var(--color-bg-secondary)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="grid lg:grid-cols-2 gap-12 items-center">
            <motion.div
              className="order-2 lg:order-1"
              initial={{ opacity: 0, x: -20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <SettingsScreenshot
                src="/screenshots/notchi-settings-media.png"
                alt="Notchi Media settings"
                title="Media Settings"
                description="Choose music source, player controls, synced lyrics, and configure per-app 5-band equalizer curves."
              />
            </motion.div>

            <motion.div
              className="order-1 lg:order-2"
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">03</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Media Player & 5-Band EQ
              </h2>
              <p className="text-body mb-6">
                Full Now Playing controls from Apple Music and Spotify. Per-app 5-band equalizer with saved curves. Synced lyrics with optional syllable timing. Motion artwork with Ken Burns style effects.
              </p>
              
              {/* Mini EQ visualization */}
              <div className="card p-5">
                <div className="flex items-center gap-4 mb-4">
                  <div className="w-12 h-12 rounded-xl bg-gradient-to-br from-pink-500 via-purple-500 to-indigo-500 flex items-center justify-center">
                    <span className="text-xl">🎵</span>
                  </div>
                  <div>
                    <p className="text-[var(--color-text-primary)] font-semibold">Electric Feel</p>
                    <p className="text-[var(--color-text-secondary)] text-sm">MGMT</p>
                  </div>
                </div>
                <div className="flex items-end justify-center gap-1.5 h-12">
                  {[0.6, 0.8, 0.5, 0.7, 0.4].map((h, i) => (
                    <motion.div
                      key={i}
                      className="w-5 rounded-t bg-gradient-to-t from-purple-500 to-indigo-400"
                      animate={{ height: `${h * 100}%` }}
                      transition={{ duration: 0.3 }}
                    />
                  ))}
                </div>
                <div className="flex justify-between mt-2 text-[10px] text-[var(--color-text-tertiary)]">
                  <span>60Hz</span>
                  <span>230Hz</span>
                  <span>910Hz</span>
                  <span>4kHz</span>
                  <span>14kHz</span>
                </div>
              </div>
            </motion.div>
          </div>
        </div>
      </section>

      {/* Feature 4: Welcome & Setup */}
      <section className="py-24 bg-[var(--color-bg-warm)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="grid lg:grid-cols-2 gap-12 items-center">
            <motion.div
              initial={{ opacity: 0, x: -20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">04</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Easy Setup
              </h2>
              <p className="text-body mb-6">
                On first launch, a friendly welcome screen guides you through permissions and customization. Get started in seconds.
              </p>
              <ul className="space-y-3 text-[var(--color-text-secondary)]">
                <li className="flex items-start gap-3">
                  <span className="text-green-500 mt-0.5">✓</span>
                  <span>Grant Accessibility for corner gestures</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-green-500 mt-0.5">✓</span>
                  <span>Choose your preferred appearance</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-green-500 mt-0.5">✓</span>
                  <span>Configure notch behavior and triggers</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-green-500 mt-0.5">✓</span>
                  <span>Pair iPhone with QR code for Portal</span>
                </li>
              </ul>
            </motion.div>

            <motion.div
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              {/* Welcome Screenshot */}
              <div className="card-elevated overflow-hidden max-w-sm mx-auto">
                <Image
                  src="/screenshots/notchi-welcome.png"
                  alt="Notchi welcome screen"
                  width={400}
                  height={500}
                  className="w-full h-auto"
                />
              </div>
              <p className="mt-3 text-center text-sm text-[var(--color-text-secondary)]">
                Welcome screen on first launch
              </p>
            </motion.div>
          </div>
        </div>
      </section>

      {/* Feature 5: Lock Screen */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-6xl mx-auto px-6">
          <FeatureSection
            number="05"
            title="Lock Screen & Face Unlock"
            description="Custom glass lock screen overlay with clock and full-screen album art. Unlock with Touch ID, password, or on-device Face ID using your Mac's camera. Face data stored only locally in Keychain."
          >
            <div className="card-elevated overflow-hidden">
              <div className="bg-gradient-to-br from-slate-900 to-slate-800 p-10 aspect-[4/3] flex flex-col items-center justify-center">
                <span className="text-6xl font-light text-white/90 mb-2">12:34</span>
                <span className="text-white/60 text-sm">Saturday, December 19</span>
                <div className="mt-6 flex items-center gap-3 px-4 py-2 rounded-full bg-white/10">
                  <span className="text-xl">🔒</span>
                  <span className="text-white/70 text-sm">Touch ID, Password, or Face ID</span>
                </div>
              </div>
            </div>
          </FeatureSection>
        </div>
      </section>

      {/* FAQ Section */}
      <section className="py-24 bg-[var(--color-bg-secondary)]">
        <div className="max-w-6xl mx-auto px-6">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-3xl md:text-4xl text-[var(--color-text-primary)] mb-4">
              Questions?
            </h2>
          </motion.div>

          <FAQ />
        </div>
      </section>

      {/* Download Section */}
      <section id="download" className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            className="text-center mb-12"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-3xl md:text-4xl text-[var(--color-text-primary)] mb-4">
              Download Notchi
            </h2>
            <p className="text-body">
              Free and open source. macOS 14 or later.
            </p>
          </motion.div>

          <div className="grid md:grid-cols-2 gap-6">
            <motion.a
              href="https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-macOS.zip"
              className="card-elevated p-6 hover:border-[var(--color-accent)] transition-colors group"
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
            >
              <div className="flex items-start gap-4">
                <div className="w-14 h-14 rounded-2xl bg-[var(--color-bg-secondary)] flex items-center justify-center">
                  <NotchiSymbol size={32} variant="primary" />
                </div>
                <div className="flex-1">
                  <div className="flex items-center gap-2 mb-1">
                    <h3 className="text-[var(--color-text-primary)] font-semibold text-lg">Notchi</h3>
                    <span className="badge text-xs">v0.1.1</span>
                  </div>
                  <p className="text-[var(--color-text-tertiary)] text-xs mb-2">com.debuggedpro.notchi</p>
                  <p className="text-[var(--color-text-secondary)] text-sm">macOS · 2.2 MB</p>
                </div>
                <svg className="w-5 h-5 text-[var(--color-text-tertiary)] group-hover:text-[var(--color-accent)] transition-colors" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M19 14l-7 7m0 0l-7-7m7 7V3" />
                </svg>
              </div>
            </motion.a>

            <motion.a
              href="https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-Portal-iOS.ipa"
              className="card-elevated p-6 hover:border-[var(--color-accent)] transition-colors group"
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ delay: 0.1 }}
            >
              <div className="flex items-start gap-4">
                <div className="w-14 h-14 rounded-2xl bg-gradient-to-br from-purple-500 to-pink-600 flex items-center justify-center text-2xl">
                  📱
                </div>
                <div className="flex-1">
                  <div className="flex items-center gap-2 mb-1">
                    <h3 className="text-[var(--color-text-primary)] font-semibold text-lg">Notchi Portal</h3>
                    <span className="badge text-xs">v0.1.1</span>
                  </div>
                  <p className="text-[var(--color-text-tertiary)] text-xs mb-2">com.debuggedpro.notchi.portal</p>
                  <p className="text-[var(--color-text-secondary)] text-sm">iPhone · 535 KB</p>
                </div>
                <svg className="w-5 h-5 text-[var(--color-text-tertiary)] group-hover:text-[var(--color-accent)] transition-colors" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                  <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M19 14l-7 7m0 0l-7-7m7 7V3" />
                </svg>
              </div>
            </motion.a>
          </div>

          <motion.div
            className="mt-8 card p-6"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h4 className="text-[var(--color-text-primary)] font-semibold mb-4">Installation Notes</h4>
            <div className="grid md:grid-cols-2 gap-6 text-sm">
              <div>
                <p className="text-[var(--color-text-primary)] font-medium mb-2">💻 macOS</p>
                <ul className="space-y-2 text-[var(--color-text-secondary)]">
                  <li>1. Unzip and move <code>Notchi.app</code> to Applications</li>
                  <li>2. Right-click → Open to bypass Gatekeeper</li>
                  <li>3. Grant Accessibility for corner gestures</li>
                </ul>
              </div>
              <div>
                <p className="text-[var(--color-text-primary)] font-medium mb-2">📱 iPhone</p>
                <ul className="space-y-2 text-[var(--color-text-secondary)]">
                  <li>1. Install via Xcode or Apple Configurator</li>
                  <li>2. Trust the developer in Settings</li>
                  <li>3. Scan QR from Notchi on Mac to pair</li>
                </ul>
              </div>
            </div>
          </motion.div>

          <div className="text-center mt-8">
            <a
              href="https://github.com/DebuggedPro/notchi/releases/latest"
              target="_blank"
              rel="noopener noreferrer"
              className="text-[var(--color-text-secondary)] hover:text-[var(--color-text-primary)] text-sm inline-flex items-center gap-2 transition-colors"
            >
              <svg className="w-4 h-4" fill="currentColor" viewBox="0 0 24 24">
                <path d="M12 0c-6.626 0-12 5.373-12 12 0 5.302 3.438 9.8 8.207 11.387.599.111.793-.261.793-.577v-2.234c-3.338.726-4.033-1.416-4.033-1.416-.546-1.387-1.333-1.756-1.333-1.756-1.089-.745.083-.729.083-.729 1.205.084 1.839 1.237 1.839 1.237 1.07 1.834 2.807 1.304 3.492.997.107-.775.418-1.305.762-1.604-2.665-.305-5.467-1.334-5.467-5.931 0-1.311.469-2.381 1.236-3.221-.124-.303-.535-1.524.117-3.176 0 0 1.008-.322 3.301 1.23.957-.266 1.983-.399 3.003-.404 1.02.005 2.047.138 3.006.404 2.291-1.552 3.297-1.23 3.297-1.23.653 1.653.242 2.874.118 3.176.77.84 1.235 1.911 1.235 3.221 0 4.609-2.807 5.624-5.479 5.921.43.372.823 1.102.823 2.222v3.293c0 .319.192.694.801.576 4.765-1.589 8.199-6.086 8.199-11.386 0-6.627-5.373-12-12-12z" />
              </svg>
              View all releases on GitHub
            </a>
          </div>
        </div>
      </section>
    </div>
  );
}
