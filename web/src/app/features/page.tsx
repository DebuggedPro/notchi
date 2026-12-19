"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import Link from "next/link";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import NotchDemo from "@/components/NotchDemo";
import CornerGesturesDemo from "@/components/CornerGesturesDemo";
import PortalDemo from "@/components/PortalDemo";
import { BadgeMascot } from "@/components/Mascot";

function AppleIcon({ className = "" }: { className?: string }) {
  return (
    <svg className={className} width="14" height="17" viewBox="0 0 14 17" fill="currentColor">
      <path d="M13.5 12.566c-.324.75-.714 1.44-1.172 2.072-.625.864-1.136 1.462-1.53 1.794-.612.546-1.268.826-1.97.842-.504 0-1.112-.143-1.82-.432-.71-.288-1.362-.431-1.958-.431-.625 0-1.295.143-2.012.431-.718.29-1.296.44-1.737.455-.673.028-1.344-.26-2.013-.866-.427-.363-.96-.986-1.6-1.869-.686-.943-1.25-2.036-1.692-3.282C.666 9.887.5 8.57.5 7.293c0-1.47.318-2.738.953-3.8.5-.853 1.165-1.526 1.998-2.02.833-.494 1.733-.746 2.702-.762.535 0 1.236.166 2.108.49.869.327 1.427.493 1.67.493.182 0 .8-.194 1.848-.58.99-.358 1.826-.507 2.513-.448 1.857.15 3.252.882 4.18 2.2-1.66 1.007-2.482 2.416-2.466 4.223.015 1.407.525 2.579 1.527 3.51.455.432.962.766 1.527 1.002-.122.356-.252.697-.39 1.024zM10.372.166c0 1.103-.403 2.133-1.206 3.085-.969 1.132-2.14 1.786-3.412 1.683a3.432 3.432 0 01-.026-.418c0-1.059.461-2.192 1.28-3.118.408-.47.928-.86 1.56-1.17.63-.307 1.226-.476 1.788-.507.016.148.016.297.016.445z" />
    </svg>
  );
}

export default function FeaturesPage() {
  return (
    <div className="relative">
      {/* Hero Section - Sky to Peach */}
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
                <AppleIcon className="w-4 h-5 shrink-0" />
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
                <AppleIcon className="w-4 h-5 shrink-0" />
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
