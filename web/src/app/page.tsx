"use client";

import { motion } from "framer-motion";
import Header from "@/components/Header";
import Footer from "@/components/Footer";
import NotchDemo from "@/components/NotchDemo";
import CornerGesturesDemo from "@/components/CornerGesturesDemo";
import FeatureCard from "@/components/FeatureCard";
import EQVisualization from "@/components/EQVisualization";
import PortalDemo from "@/components/PortalDemo";
import ScreenshotGallery from "@/components/ScreenshotGallery";
import DownloadSection from "@/components/DownloadSection";

const springConfig = {
  type: "spring" as const,
  stiffness: 300,
  damping: 25,
};

const features = [
  {
    icon: "🎵",
    title: "Now Playing & Synced Lyrics",
    description:
      "Full media controls with Apple Music and Spotify support. View synced lyrics with optional syllable timing right in the notch.",
    gradient: "from-pink-500/20 to-rose-500/20",
  },
  {
    icon: "⏱️",
    title: "Quick Timers",
    description:
      "Start countdown timers with one click. +1m, +5m, +15m buttons right in the expanded dashboard with ring, pulse, and haptic feedback.",
    gradient: "from-orange-500/20 to-amber-500/20",
  },
  {
    icon: "🔋",
    title: "Battery & Power Monitoring",
    description:
      "Live battery percentage, charging status, and Low Power Mode indicators with optional notifications. Always visible at a glance.",
    gradient: "from-green-500/20 to-emerald-500/20",
  },
  {
    icon: "🌤️",
    title: "Weather & Focus",
    description:
      "Current weather from Open-Meteo using approximate location or a city you choose. See your Focus status and toggle it instantly.",
    gradient: "from-blue-500/20 to-cyan-500/20",
  },
  {
    icon: "🎧",
    title: "AirPods Status",
    description:
      "See AirPods name and battery at a glance. Save your preferred listening mode that runs the Notchi AirPods Mode Shortcut if you create one.",
    gradient: "from-purple-500/20 to-violet-500/20",
  },
  {
    icon: "🔒",
    title: "Lock Screen Overlay",
    description:
      "Custom glass lock screen with clock, full-screen album art, and widgets. Unlock with Touch ID, password, or on-device Face ID using your Mac's camera.",
    gradient: "from-indigo-500/20 to-blue-500/20",
  },
  {
    icon: "🎛️",
    title: "Volume & Brightness HUD",
    description:
      "Beautiful system overlays for volume and brightness changes displayed elegantly in the notch area.",
    gradient: "from-yellow-500/20 to-orange-500/20",
  },
  {
    icon: "🤖",
    title: "Coding Assistant Status",
    description:
      "Claude Code and Codex activity and token counts read from local files. Perfect for developers tracking AI usage.",
    gradient: "from-teal-500/20 to-green-500/20",
  },
];

export default function Home() {
  return (
    <main className="relative min-h-screen bg-background overflow-hidden">
      {/* Background effects */}
      <div className="fixed inset-0 pointer-events-none">
        <div className="absolute top-0 left-1/4 w-[600px] h-[600px] bg-indigo-500/10 rounded-full blur-[120px]" />
        <div className="absolute bottom-0 right-1/4 w-[600px] h-[600px] bg-purple-500/10 rounded-full blur-[120px]" />
      </div>

      {/* Noise overlay */}
      <div className="fixed inset-0 pointer-events-none noise-overlay" />

      <Header />

      {/* Hero Section */}
      <section className="relative min-h-screen flex flex-col items-center justify-center px-4 pt-20">
        <motion.div
          className="text-center max-w-4xl mx-auto mb-12"
          initial={{ opacity: 0, y: 30 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ ...springConfig, delay: 0.1 }}
        >
          <motion.div
            className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-white/5 border border-white/10 mb-6"
            initial={{ opacity: 0, scale: 0.9 }}
            animate={{ opacity: 1, scale: 1 }}
            transition={{ ...springConfig, delay: 0.2 }}
          >
            <span className="text-sm">🎉</span>
            <span className="text-white/70 text-sm">v0.1.1 now available</span>
          </motion.div>

          <h1 className="text-5xl sm:text-6xl md:text-7xl font-bold tracking-tight mb-6">
            <span className="gradient-text">Your notch,</span>
            <br />
            <span className="accent-gradient-text">finally alive.</span>
          </h1>

          <p className="text-xl text-white/60 max-w-2xl mx-auto leading-relaxed">
            Notchi transforms the MacBook notch into a live dashboard with media
            controls, timers, battery status, and powerful corner gestures.
            Plus Notchi Portal for seamless iPhone-to-Mac file transfer.
          </p>

          <div className="flex flex-col sm:flex-row items-center justify-center gap-4 mt-8">
            <a
              href="#download"
              className="px-8 py-3 rounded-full bg-white text-black font-semibold hover:bg-white/90 transition-colors shadow-lg shadow-white/10"
            >
              Download Free
            </a>
            <a
              href="https://github.com/DebuggedPro/notchi"
              target="_blank"
              rel="noopener noreferrer"
              className="px-8 py-3 rounded-full bg-white/10 text-white font-semibold hover:bg-white/20 transition-colors border border-white/10"
            >
              View on GitHub
            </a>
          </div>
        </motion.div>

        {/* Interactive Notch Demo */}
        <motion.div
          className="w-full max-w-4xl mx-auto"
          initial={{ opacity: 0, y: 50 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ ...springConfig, delay: 0.3 }}
        >
          <NotchDemo />
        </motion.div>

        {/* Scroll indicator */}
        <motion.div
          className="absolute bottom-8 left-1/2 -translate-x-1/2"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          transition={{ delay: 1 }}
        >
          <motion.div
            className="w-6 h-10 rounded-full border-2 border-white/30 flex items-start justify-center p-2"
            animate={{ y: [0, 5, 0] }}
            transition={{ duration: 1.5, repeat: Infinity }}
          >
            <div className="w-1 h-2 bg-white/50 rounded-full" />
          </motion.div>
        </motion.div>
      </section>

      {/* Features Section */}
      <section id="features" className="relative py-32 px-4">
        <div className="max-w-7xl mx-auto">
          <motion.div
            className="text-center mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={springConfig}
          >
            <h2 className="text-4xl md:text-5xl font-bold mb-4">
              <span className="gradient-text">Everything in your notch</span>
            </h2>
            <p className="text-white/60 text-lg max-w-2xl mx-auto">
              A unified dashboard that keeps you informed without taking over
              your screen. Hover to expand, click outside to collapse.
            </p>
          </motion.div>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
            {features.map((feature, index) => (
              <FeatureCard
                key={feature.title}
                icon={feature.icon}
                title={feature.title}
                description={feature.description}
                gradient={feature.gradient}
                delay={index * 0.05}
              />
            ))}
          </div>

          {/* EQ Visualization */}
          <motion.div
            className="mt-16 max-w-xl mx-auto"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={springConfig}
          >
            <EQVisualization />
          </motion.div>
        </div>
      </section>

      {/* Corner Gestures Section */}
      <section id="gestures" className="relative py-32 px-4 bg-gradient-to-b from-transparent via-white/[0.02] to-transparent">
        <div className="max-w-7xl mx-auto">
          <motion.div
            className="text-center mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={springConfig}
          >
            <h2 className="text-4xl md:text-5xl font-bold mb-4">
              <span className="gradient-text">Corner Gestures</span>
            </h2>
            <p className="text-white/60 text-lg max-w-2xl mx-auto">
              Close tabs, windows, and apps with a simple gesture. Move your
              pointer to any corner and swipe, middle-click, or Option-click.
            </p>
          </motion.div>

          <motion.div
            initial={{ opacity: 0, y: 30 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={{ ...springConfig, delay: 0.1 }}
          >
            <CornerGesturesDemo />
          </motion.div>

          {/* Gesture actions list */}
          <motion.div
            className="mt-16 grid sm:grid-cols-2 lg:grid-cols-4 gap-4 max-w-4xl mx-auto"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={{ ...springConfig, delay: 0.2 }}
          >
            {[
              { action: "Close Tab", shortcut: "⌘W", corner: "Top-Left" },
              { action: "Close Window", shortcut: "", corner: "Top-Right" },
              { action: "Quit App", shortcut: "Graceful", corner: "Bottom-Left" },
              { action: "Dismiss", shortcut: "Dialog/Notif", corner: "Bottom-Right" },
            ].map((item) => (
              <div
                key={item.corner}
                className="p-4 rounded-xl bg-white/5 border border-white/10 text-center"
              >
                <p className="text-white/40 text-xs mb-1">{item.corner}</p>
                <p className="text-white font-medium">{item.action}</p>
                {item.shortcut && (
                  <p className="text-white/60 text-sm mt-1">{item.shortcut}</p>
                )}
              </div>
            ))}
          </motion.div>

          <p className="text-center text-white/40 text-sm mt-8">
            Plus: Hide, Minimize, Toggle Notch, Lock Screen, Quit Specific App
          </p>
        </div>
      </section>

      {/* Portal Section */}
      <section id="portal" className="relative py-32 px-4">
        <div className="max-w-7xl mx-auto">
          <motion.div
            className="text-center mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={springConfig}
          >
            <h2 className="text-4xl md:text-5xl font-bold mb-4">
              <span className="gradient-text">Notchi Portal</span>
            </h2>
            <p className="text-white/60 text-lg max-w-2xl mx-auto">
              Direct local transfer between your iPhone and Mac. Photos, videos,
              and files over Wi-Fi or peer-to-peer. Nothing uploaded to any
              cloud.
            </p>
          </motion.div>

          <motion.div
            className="max-w-2xl mx-auto"
            initial={{ opacity: 0, y: 30 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={{ ...springConfig, delay: 0.1 }}
          >
            <PortalDemo />
          </motion.div>
        </div>
      </section>

      {/* Screenshots Section */}
      <section id="screenshots" className="relative py-32 px-4 bg-gradient-to-b from-transparent via-white/[0.02] to-transparent">
        <div className="max-w-5xl mx-auto">
          <motion.div
            className="text-center mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={springConfig}
          >
            <h2 className="text-4xl md:text-5xl font-bold mb-4">
              <span className="gradient-text">See it in action</span>
            </h2>
            <p className="text-white/60 text-lg max-w-2xl mx-auto">
              Real screenshots from Notchi. The notch bar, expanded dashboard,
              settings, and welcome screen.
            </p>
          </motion.div>

          <motion.div
            initial={{ opacity: 0, y: 30 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={{ ...springConfig, delay: 0.1 }}
          >
            <ScreenshotGallery />
          </motion.div>
        </div>
      </section>

      {/* Download Section */}
      <section id="download" className="relative py-32 px-4">
        <div className="max-w-4xl mx-auto">
          <motion.div
            className="text-center mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={springConfig}
          >
            <h2 className="text-4xl md:text-5xl font-bold mb-4">
              <span className="gradient-text">Download Notchi</span>
            </h2>
            <p className="text-white/60 text-lg max-w-2xl mx-auto">
              Free and open source. Get the Mac app and the iPhone companion to
              start using your notch.
            </p>
          </motion.div>

          <DownloadSection />
        </div>
      </section>

      <Footer />
    </main>
  );
}
