"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import Link from "next/link";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import NotchDemo from "@/components/NotchDemo";
import CornerGesturesDemo from "@/components/CornerGesturesDemo";
import PortalDemo from "@/components/PortalDemo";
import { BadgeMascot } from "@/components/Mascot";
import { AppleIcon } from "@/components/AppleIcon";

export default function FeaturesPage() {
  return (
    <div className="relative">
      {/* Hero Section - Sky to Peach */}
      <section className="relative isolate overflow-hidden pt-[88px] md:pt-[96px] bg-hero-gradient-short">
        <CloudLeft />
        <CloudRight />

        <div className="section-container relative z-10 pt-10 sm:pt-12 md:pt-14 pb-20 md:pb-24">
          <motion.div
            className="text-center max-w-3xl mx-auto"
            initial={{ opacity: 0, y: 30 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.6 }}
          >
            <div className="badge-frosted mb-8 inline-flex items-center gap-2">
              <BadgeMascot />
              <span>Features</span>
            </div>

            <h1 className="text-hero mb-6">
              Everything Notchi<br />
              does, in one place.
            </h1>

            <p className="text-body text-lg md:text-xl max-w-2xl mx-auto mb-10">
              Media controls, corner gestures, iPhone transfer, and more. All from your notch.
            </p>

            <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
              <Link href="/#download" className="btn-blue">
                <AppleIcon className="w-5 h-5 shrink-0" />
                Download Notchi
              </Link>
              <Link href="/docs" className="btn-white">
                See documentation
              </Link>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Feature 01: Notch Dashboard */}
      <section className="py-24 bg-white">
        <div className="section-container">
          <div className="grid lg:grid-cols-2 gap-12 items-center">
            <motion.div
              initial={{ opacity: 0, x: -30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="text-sm text-[#86868B] mb-2 block">01</span>
              <h2 className="text-section-title mb-6">
                Notch Dashboard
              </h2>
              <p className="text-body mb-6">
                The notch bar joins flush with your MacBook&apos;s camera cutout, showing the current app and battery. Hover or click to expand into a full dashboard.
              </p>
              <ul className="space-y-3 text-[#6E6E73]">
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Media controls with artwork, scrubber, and waveform</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Quick timers: +1m, +5m, +15m with haptic feedback</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Battery, Weather, Focus status at a glance</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Live activities: music, AirPods, Portal, coding assistants</span>
                </li>
              </ul>
            </motion.div>
            <motion.div
              initial={{ opacity: 0, x: 30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <NotchDemo />
            </motion.div>
          </div>

          {/* Real Screenshots */}
          <div className="grid md:grid-cols-2 gap-8 mt-16">
            <motion.div
              className="bg-[#1A1A1A] rounded-3xl p-8"
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
            >
              <Image
                src="/screenshots/notchi-notch-collapsed.png"
                alt="Collapsed notch"
                width={500}
                height={80}
                className="w-full h-auto rounded-xl"
              />
              <p className="text-white/60 text-sm mt-4 text-center">Collapsed — blends with your notch</p>
            </motion.div>
            <motion.div
              className="bg-[#1A1A1A] rounded-3xl p-8"
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ delay: 0.1 }}
            >
              <Image
                src="/screenshots/notchi-notch-expanded.png"
                alt="Expanded notch"
                width={500}
                height={200}
                className="w-full h-auto rounded-xl"
              />
              <p className="text-white/60 text-sm mt-4 text-center">Expanded — full dashboard</p>
            </motion.div>
          </div>
        </div>
      </section>

      {/* Feature 02: Corner Gestures */}
      <section className="py-24 bg-[#F8F8FA]">
        <div className="section-container">
          <div className="grid lg:grid-cols-2 gap-12 items-center">
            <motion.div
              className="order-2 lg:order-1"
              initial={{ opacity: 0, x: -30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <CornerGesturesDemo />
            </motion.div>
            <motion.div
              className="order-1 lg:order-2"
              initial={{ opacity: 0, x: 30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="text-sm text-[#86868B] mb-2 block">02</span>
              <h2 className="text-section-title mb-6">
                Corner Gestures
              </h2>
              <p className="text-body mb-6">
                Close tabs, windows, and apps with a simple gesture. Move your pointer to any corner and trigger an action.
              </p>
              <ul className="space-y-3 text-[#6E6E73]">
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Two-finger trackpad swipe or scroll wheel</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Middle-click or Option + left-click</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Safe quitting that respects unsaved changes</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Customizable action per corner</span>
                </li>
              </ul>
            </motion.div>
          </div>

          {/* Gestures Settings Screenshot */}
          <motion.div
            className="mt-16 max-w-3xl mx-auto"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <div className="bg-white rounded-3xl shadow-xl overflow-hidden">
              <Image
                src="/screenshots/notchi-settings-gestures.png"
                alt="Gestures settings"
                width={800}
                height={500}
                className="w-full h-auto"
              />
            </div>
            <p className="text-[#86868B] text-sm mt-4 text-center">Configure gestures in Settings</p>
          </motion.div>
        </div>
      </section>

      {/* Feature 03: Notchi Portal */}
      <section className="py-24 bg-white">
        <div className="section-container">
          <div className="grid lg:grid-cols-2 gap-12 items-center">
            <motion.div
              initial={{ opacity: 0, x: -30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="text-sm text-[#86868B] mb-2 block">03</span>
              <h2 className="text-section-title mb-6">
                Notchi Portal
              </h2>
              <p className="text-body mb-6">
                Direct local transfer between your iPhone and Mac. Photos, videos, and files over Wi-Fi or peer-to-peer. Nothing uploaded to any cloud.
              </p>
              <ul className="space-y-3 text-[#6E6E73]">
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Bonjour discovery over local network</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>QR code pairing (notchi://pair)</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>SHA-256 duplicate prevention</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Optional clipboard sharing</span>
                </li>
              </ul>
            </motion.div>
            <motion.div
              initial={{ opacity: 0, x: 30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <PortalDemo />
            </motion.div>
          </div>
        </div>
      </section>

      {/* Feature 04: Media & EQ */}
      <section className="py-24 bg-[#F8F8FA]">
        <div className="section-container">
          <div className="grid lg:grid-cols-2 gap-12 items-center">
            <motion.div
              className="order-2 lg:order-1"
              initial={{ opacity: 0, x: -30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <div className="bg-white rounded-3xl shadow-xl overflow-hidden">
                <Image
                  src="/screenshots/notchi-settings-media.png"
                  alt="Media settings"
                  width={800}
                  height={500}
                  className="w-full h-auto"
                />
              </div>
            </motion.div>
            <motion.div
              className="order-1 lg:order-2"
              initial={{ opacity: 0, x: 30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <span className="text-sm text-[#86868B] mb-2 block">04</span>
              <h2 className="text-section-title mb-6">
                Media & 5-Band EQ
              </h2>
              <p className="text-body mb-6">
                Full Now Playing from Apple Music and Spotify. Synced lyrics with syllable timing. Per-app 5-band equalizer with saved curves.
              </p>
              <ul className="space-y-3 text-[#6E6E73]">
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Automatic music source selection</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Player card with artwork, scrubber, waveform</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>5 bands: 60Hz, 230Hz, 910Hz, 4kHz, 14kHz</span>
                </li>
                <li className="flex items-start gap-3">
                  <span className="text-[#3B82F6] mt-1">•</span>
                  <span>Motion artwork with Ken Burns effects</span>
                </li>
              </ul>
            </motion.div>
          </div>
        </div>
      </section>

      {/* More Features Grid */}
      <section className="py-24 bg-white">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-section-title mb-4">
              And more
            </h2>
          </motion.div>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
            {[
              { icon: "/icons/battery.png", title: "Battery Monitoring", desc: "Charging indicators, Low Power Mode, optional notifications" },
              { icon: "/icons/volume.png", title: "Volume & Brightness HUD", desc: "Beautiful system overlays in the notch area" },
              { icon: "/icons/headphones.png", title: "AirPods Status", desc: "Name, battery, and listening mode Shortcut support" },
              { icon: "/icons/weather.png", title: "Weather", desc: "Open-Meteo using approximate location or chosen city" },
              { icon: "/icons/target.png", title: "Focus Status", desc: "See and toggle Focus from the notch" },
              { icon: "/icons/robot.png", title: "Coding Assistants", desc: "Claude Code and Codex activity and token counts" },
              { icon: "/icons/timer.png", title: "Clock Timers", desc: "Ring, pulse, and haptics until dismissed" },
              { icon: "/icons/menu.png", title: "Menu Bar Panel", desc: "Glass panel with outputs, activities, equalizer, settings" },
              { icon: "/icons/paint.png", title: "Appearances", desc: "Liquid Glass, Light, and Dark themes" },
            ].map((feature, i) => (
              <motion.div
                key={feature.title}
                className="bg-[#F8F8FA] rounded-2xl p-6"
                initial={{ opacity: 0, y: 20 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: i * 0.05 }}
              >
                <Image
                  src={feature.icon}
                  alt={feature.title}
                  width={40}
                  height={40}
                  className="w-10 h-10 mb-3 object-contain"
                />
                <h4 className="text-[#1D1D1F] font-semibold mb-2">{feature.title}</h4>
                <p className="text-[#6E6E73] text-sm">{feature.desc}</p>
              </motion.div>
            ))}
          </div>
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
              Ready to get started?
            </h2>
            <p className="text-body mb-8 max-w-lg mx-auto">
              Download Notchi for free and transform your MacBook notch.
            </p>
            <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
              <Link href="/#download" className="btn-blue">
                <AppleIcon className="w-5 h-5 shrink-0" />
                Download Notchi
              </Link>
              <Link href="/docs" className="btn-white">
                Read the docs
              </Link>
            </div>
          </motion.div>
        </div>
      </section>
    </div>
  );
}
