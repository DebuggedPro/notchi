"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import NotchDemo from "@/components/NotchDemo";
import CornerGesturesDemo from "@/components/CornerGesturesDemo";
import PortalDemo from "@/components/PortalDemo";
import { NotchScreenshotPair, SettingsScreenshot } from "@/components/ScreenshotFrame";

export default function FeaturesPage() {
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
              Features
            </h1>
            <p className="text-body text-lg">
              Everything Notchi does for your Mac.
            </p>
          </motion.div>
        </div>
      </section>

      {/* Feature 1: Notch Dashboard */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="flex flex-col lg:flex-row items-center gap-12 mb-16">
            <motion.div
              className="flex-1 max-w-lg"
              initial={{ opacity: 0, x: -20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">01</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Notch Bar & Dashboard
              </h2>
              <p className="text-body mb-6">
                The notch bar joins flush with your MacBook&apos;s camera cutout, showing the current app and battery. Hover or click to expand into a full dashboard.
              </p>
              <ul className="space-y-3 text-[var(--color-text-secondary)]">
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Media controls with artwork, scrubber, and waveform</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Quick timers: +1m, +5m, +15m with haptic feedback</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Battery, Weather, Focus status at a glance</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Live activities: music, AirPods, Portal, coding assistants</span>
                </li>
              </ul>
            </motion.div>
            <motion.div
              className="flex-1 w-full"
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <NotchDemo />
            </motion.div>
          </div>

          {/* Real Screenshots of Notch */}
          <NotchScreenshotPair
            collapsedSrc="/screenshots/notchi-notch-collapsed.png"
            expandedSrc="/screenshots/notchi-notch-expanded.png"
            className="mt-8"
          />
        </div>
      </section>

      {/* Feature 2: Corner Gestures */}
      <section className="py-24 bg-[var(--color-bg-warm)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="flex flex-col lg:flex-row-reverse items-center gap-12 mb-16">
            <motion.div
              className="flex-1 max-w-lg"
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">02</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Corner Gestures
              </h2>
              <p className="text-body mb-6">
                Close tabs, windows, and apps with a simple gesture. Move your pointer to any screen corner and trigger an action.
              </p>
              <ul className="space-y-3 text-[var(--color-text-secondary)]">
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Two-finger trackpad swipe or scroll wheel</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Middle-click or Option + left-click</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Safe quitting that respects unsaved changes</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Customizable action per corner</span>
                </li>
              </ul>
            </motion.div>
            <motion.div
              className="flex-1 w-full"
              initial={{ opacity: 0, x: -20 }}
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

      {/* Feature 3: Portal */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="flex flex-col lg:flex-row items-center gap-12">
            <motion.div
              className="flex-1 max-w-lg"
              initial={{ opacity: 0, x: -20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">03</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Notchi Portal
              </h2>
              <p className="text-body mb-6">
                Direct local transfer between your iPhone and Mac. Photos, videos, and files over Wi-Fi or peer-to-peer. Nothing uploaded to any cloud.
              </p>
              <ul className="space-y-3 text-[var(--color-text-secondary)]">
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Bonjour discovery over local network</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>QR code pairing (notchi://pair)</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>SHA-256 duplicate prevention</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Optional clipboard sharing</span>
                </li>
              </ul>
            </motion.div>
            <motion.div
              className="flex-1 w-full max-w-lg"
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <PortalDemo />
            </motion.div>
          </div>
        </div>
      </section>

      {/* Feature 4: Media & EQ */}
      <section className="py-24 bg-[var(--color-bg-secondary)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="flex flex-col lg:flex-row-reverse items-center gap-12">
            <motion.div
              className="flex-1 max-w-lg"
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">04</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Media, Lyrics & Equalizer
              </h2>
              <p className="text-body mb-6">
                Full Now Playing from Apple Music and Spotify. Synced lyrics with syllable timing. Per-app 5-band equalizer with saved curves.
              </p>
              <ul className="space-y-3 text-[var(--color-text-secondary)]">
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Automatic music source selection</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Player card with artwork, scrubber, waveform</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>5 bands: 60Hz, 230Hz, 910Hz, 4kHz, 14kHz</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Motion artwork with Ken Burns effects</span>
                </li>
              </ul>
            </motion.div>
            <motion.div
              className="flex-1 w-full"
              initial={{ opacity: 0, x: -20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <SettingsScreenshot
                src="/screenshots/notchi-settings-media.png"
                alt="Notchi Media settings"
                title="Media Settings"
                description="Choose music source, enable synced lyrics, and configure per-app equalizer curves."
              />
            </motion.div>
          </div>
        </div>
      </section>

      {/* Feature 5: Lock Screen */}
      <section className="py-24 bg-[var(--color-bg-warm)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="flex flex-col lg:flex-row items-center gap-12">
            <motion.div
              className="flex-1 max-w-lg"
              initial={{ opacity: 0, x: -20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">05</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Lock Screen & Face Unlock
              </h2>
              <p className="text-body mb-6">
                Custom glass lock screen overlay with clock, widgets, and full-screen album art. Multiple unlock methods for security and convenience.
              </p>
              <ul className="space-y-3 text-[var(--color-text-secondary)]">
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Touch ID unlock</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>PBKDF2-SHA256 password in Keychain</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>On-device Face ID using Mac camera</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[var(--color-accent)] mt-1">•</span>
                  <span>Face data stored locally only</span>
                </li>
              </ul>
            </motion.div>
            <motion.div
              className="flex-1 w-full max-w-lg"
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <div className="card-elevated overflow-hidden">
                <div className="bg-gradient-to-br from-slate-900 to-slate-800 p-12 aspect-[4/3] flex flex-col items-center justify-center">
                  <span className="text-7xl font-light text-white/90 mb-3">12:34</span>
                  <span className="text-white/60">Saturday, December 19</span>
                  <div className="mt-8 flex items-center gap-3 px-4 py-2 rounded-full bg-white/10">
                    <span className="text-xl">🔒</span>
                    <span className="text-white/70 text-sm">Touch ID, Password, or Face ID</span>
                  </div>
                </div>
              </div>
            </motion.div>
          </div>
        </div>
      </section>

      {/* Welcome Screen Section */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="flex flex-col lg:flex-row-reverse items-center gap-12">
            <motion.div
              className="flex-1 max-w-lg"
              initial={{ opacity: 0, x: 20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="feature-number mb-4 inline-flex">06</span>
              <h2 className="text-display text-3xl text-[var(--color-text-primary)] mb-4">
                Easy Onboarding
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
              className="flex-1 w-full max-w-sm"
              initial={{ opacity: 0, x: -20 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <div className="card-elevated overflow-hidden">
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

      {/* More Features Grid */}
      <section className="py-24 bg-[var(--color-bg-secondary)]">
        <div className="max-w-6xl mx-auto px-6">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-3xl md:text-4xl text-[var(--color-text-primary)] mb-4">
              And more
            </h2>
          </motion.div>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
            {[
              { icon: "🔋", title: "Battery Monitoring", desc: "Charging indicators, Low Power Mode, optional notifications" },
              { icon: "🔊", title: "Volume & Brightness HUD", desc: "Beautiful system overlays in the notch area" },
              { icon: "🎧", title: "AirPods Status", desc: "Name, battery, and listening mode Shortcut support" },
              { icon: "🌤️", title: "Weather", desc: "Open-Meteo using approximate location or chosen city" },
              { icon: "🎯", title: "Focus Status", desc: "See and toggle Focus from the notch" },
              { icon: "🤖", title: "Coding Assistants", desc: "Claude Code and Codex activity and token counts" },
              { icon: "⏱️", title: "Clock Timers", desc: "Ring, pulse, and haptics until dismissed" },
              { icon: "📋", title: "Menu Bar Panel", desc: "Glass panel with outputs, activities, equalizer, settings" },
              { icon: "🎨", title: "Appearances", desc: "Liquid Glass, Light, and Dark themes" },
            ].map((feature, i) => (
              <motion.div
                key={feature.title}
                className="card p-6"
                initial={{ opacity: 0, y: 20 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: i * 0.05 }}
              >
                <span className="text-2xl mb-3 block">{feature.icon}</span>
                <h4 className="text-[var(--color-text-primary)] font-semibold mb-2">{feature.title}</h4>
                <p className="text-[var(--color-text-secondary)] text-sm">{feature.desc}</p>
              </motion.div>
            ))}
          </div>
        </div>
      </section>
    </div>
  );
}
