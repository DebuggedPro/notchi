"use client";

import { motion } from "framer-motion";
import { FeatureCard } from "./FeatureCard";
import { triggerMascotEvent } from "@/lib/mascotContext";

const FEATURES = [
  {
    icon: "/icons/layout-dashboard.svg",
    title: "Notch Dashboard",
    description:
      "Transform the MacBook notch into a live dashboard showing now playing, battery, weather, and quick timers — all at a glance.",
  },
  {
    icon: "/icons/corners.svg",
    title: "Corner Gestures",
    description:
      "Close tabs, windows, or apps with intuitive trackpad swipes in screen corners. Fully customizable and safe — apps can still ask about unsaved changes.",
  },
  {
    icon: "/icons/smartphone.svg",
    title: "iPhone Portal",
    description:
      "Transfer photos, videos, and files between your iPhone and Mac over local Wi-Fi. No cloud upload, no server — direct peer-to-peer.",
  },
  {
    icon: "/icons/music.svg",
    title: "Media Controls",
    description:
      "Full media player with Apple Music and Spotify support, live lyrics, 5-band equalizer, and Ken Burns artwork motion.",
  },
  {
    icon: "/icons/lock.svg",
    title: "Lock Screen & Face ID",
    description:
      "Custom lock screen overlay with Touch ID, password, or Face Unlock using your Mac's camera. Data stays on your device.",
  },
  {
    icon: "/icons/zap.svg",
    title: "Live Activities",
    description:
      "AirPods battery, volume indicators, coding assistant status, and more — all as compact live activities in your notch.",
  },
];

export function Features() {
  return (
    <section id="features" className="py-24 sm:py-32 px-4 sm:px-6">
      <div className="max-w-6xl mx-auto">
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.6 }}
          className="text-center mb-16"
        >
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-sky-100/80 text-sky-600 text-sm font-medium mb-4">
            <img src="/icons/sparkle.svg" alt="" className="w-4 h-4" />
            Features
          </div>
          <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-ink mb-4">
            Everything in Your Notch
          </h2>
          <p className="text-lg text-ink-light max-w-2xl mx-auto">
            Notchi packs a powerful set of features into the most underused real
            estate on your MacBook.
          </p>
        </motion.div>

        <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-6">
          {FEATURES.map((feature, index) => (
            <motion.div
              key={feature.title}
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ delay: index * 0.1, duration: 0.5 }}
              onClick={() => {
                if (feature.title === "Corner Gestures") {
                  triggerMascotEvent("spin");
                }
              }}
            >
              <FeatureCard
                icon={feature.icon}
                title={feature.title}
                description={feature.description}
              />
            </motion.div>
          ))}
        </div>
      </div>
    </section>
  );
}
