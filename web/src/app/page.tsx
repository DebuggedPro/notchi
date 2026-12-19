"use client";

import { motion, useScroll, useTransform } from "framer-motion";
import { useRef } from "react";
import Image from "next/image";
import Link from "next/link";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import NotchDemo from "@/components/NotchDemo";
import CornerGesturesDemo from "@/components/CornerGesturesDemo";
import PortalDemo from "@/components/PortalDemo";
import FAQ from "@/components/FAQ";
import Waitlist from "@/components/Waitlist";
import { FloatingMascot, BadgeMascot } from "@/components/Mascot";
import { triggerMascotEvent } from "@/lib/mascotContext";
import { useDownloadModal, MACOS_DOWNLOAD_URL } from "@/lib/downloadModalContext";
import { playClickPop, playHoverTick } from "@/lib/sound";
import { AppleIcon } from "@/components/AppleIcon";
import { InstallGuideCompact } from "@/components/InstallGuideCard";

const appIcons = [
  { name: "Finder", emoji: "📁", icon: "/icons/folder.png" },
  { name: "Safari", emoji: "🧭", icon: "/icons/wifi.png" },
  { name: "Spotify", emoji: "🎵", icon: "/icons/music.png" },
  { name: "Apple Music", emoji: "🎧", icon: "/icons/headphones.png" },
  { name: "Cursor", emoji: "⌨️", icon: "/icons/code.png" },
  { name: "Slack", emoji: "💬", icon: "/icons/team.png" },
  { name: "Chrome", emoji: "🌐", icon: "/icons/wifi.png" },
  { name: "Discord", emoji: "🎮", icon: "/icons/play.png" },
];

function GitHubIcon({ className = "" }: { className?: string }) {
  return (
    <svg className={className} width="18" height="18" viewBox="0 0 24 24" fill="currentColor">
      <path d="M12 0c-6.626 0-12 5.373-12 12 0 5.302 3.438 9.8 8.207 11.387.599.111.793-.261.793-.577v-2.234c-3.338.726-4.033-1.416-4.033-1.416-.546-1.387-1.333-1.756-1.333-1.756-1.089-.745.083-.729.083-.729 1.205.084 1.839 1.237 1.839 1.237 1.07 1.834 2.807 1.304 3.492.997.107-.775.418-1.305.762-1.604-2.665-.305-5.467-1.334-5.467-5.931 0-1.311.469-2.381 1.236-3.221-.124-.303-.535-1.524.117-3.176 0 0 1.008-.322 3.301 1.23.957-.266 1.983-.399 3.003-.404 1.02.005 2.047.138 3.006.404 2.291-1.552 3.297-1.23 3.297-1.23.653 1.653.242 2.874.118 3.176.77.84 1.235 1.911 1.235 3.221 0 4.609-2.807 5.624-5.479 5.921.43.372.823 1.102.823 2.222v3.293c0 .319.192.694.801.576 4.765-1.589 8.199-6.086 8.199-11.386 0-6.627-5.373-12-12-12z"/>
    </svg>
  );
}

function InteractiveButton({
  href,
  onClick,
  className,
  children,
  external = false,
}: {
  href: string;
  onClick?: () => void;
  className: string;
  children: React.ReactNode;
  external?: boolean;
}) {
  const handleClick = () => {
    playClickPop();
    onClick?.();
  };

  const handleMouseEnter = () => {
    playHoverTick();
  };

  if (external) {
    return (
      <motion.a
        href={href}
        target="_blank"
        rel="noopener noreferrer"
        className={className}
        onClick={handleClick}
        onMouseEnter={handleMouseEnter}
        whileHover={{ scale: 1.02 }}
        whileTap={{ scale: 0.98 }}
      >
        {children}
      </motion.a>
    );
  }

  return (
    <Link href={href} passHref legacyBehavior>
      <motion.a
        className={className}
        onClick={handleClick}
        onMouseEnter={handleMouseEnter}
        whileHover={{ scale: 1.02 }}
        whileTap={{ scale: 0.98 }}
      >
        {children}
      </motion.a>
    </Link>
  );
}

function MacDownloadButton({
  className,
  children,
}: {
  className: string;
  children: React.ReactNode;
}) {
  const { triggerDownload } = useDownloadModal();

  const handleClick = () => {
    playClickPop();
    triggerMascotEvent("jump");
    triggerDownload(MACOS_DOWNLOAD_URL);
  };

  const handleMouseEnter = () => {
    playHoverTick();
  };

  return (
    <motion.button
      className={className}
      onClick={handleClick}
      onMouseEnter={handleMouseEnter}
      whileHover={{ scale: 1.02 }}
      whileTap={{ scale: 0.98 }}
    >
      {children}
    </motion.button>
  );
}

export default function Home() {
  const heroRef = useRef(null);
  const { scrollYProgress } = useScroll({
    target: heroRef,
    offset: ["start start", "end start"],
  });
  const heroY = useTransform(scrollYProgress, [0, 1], [0, 100]);

  const handleGitHubClick = () => {
    triggerMascotEvent("wave");
  };

  return (
    <div className="relative overflow-x-clip">
      {/* ============================================
          HERO SECTION - Sky to Peach Gradient
          ============================================ */}
      <section ref={heroRef} className="relative isolate overflow-hidden pt-[88px] md:pt-[96px] bg-hero-gradient min-h-screen">
        {/* Decorative clouds */}
        <CloudLeft />
        <CloudRight />

        <div className="section-container relative z-10 pt-10 sm:pt-12 md:pt-14 pb-20 md:pb-24">
          {/* Notch-first load cascade: header wakes at 0.0s, then content builds downward */}
          <motion.div
            className="text-center max-w-4xl mx-auto"
            style={{ y: heroY }}
          >
            {/* 0.32s — version badge */}
            <motion.div
              className="badge-frosted mb-8 inline-flex items-center gap-2"
              initial={{ opacity: 0, y: 14, scale: 0.94 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              transition={{ delay: 0.32, duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
            >
              <BadgeMascot />
              <span>v0.1.14 now available</span>
            </motion.div>

            {/* 0.46s — hero headline */}
            <motion.h1
              className="text-hero mb-6"
              initial={{ opacity: 0, y: 22 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: 0.46, duration: 0.55, ease: [0.22, 1, 0.36, 1] }}
            >
              Your notch,<br />
              finally alive.
            </motion.h1>

            {/* 0.60s — subheadline */}
            <motion.p
              className="text-body text-lg md:text-xl max-w-2xl mx-auto mb-10"
              initial={{ opacity: 0, y: 16 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: 0.6, duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
            >
              Clear iOS Liquid Glass, a 20-app circular icon-ring CPU monitor, per-profile Chrome closing, active AI conversations with one-click thread jump, and Live · 24h · 7d runtime tracking. Plus media, Portal, and corner gestures.
            </motion.p>

            {/* 0.72s — CTAs + macOS note */}
            <motion.div
              initial={{ opacity: 0, y: 14 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ delay: 0.72, duration: 0.5, ease: [0.22, 1, 0.36, 1] }}
            >
              <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
                <MacDownloadButton className="btn-blue">
                  <AppleIcon className="w-5 h-5 shrink-0" />
                  Download for Mac
                </MacDownloadButton>
                <InteractiveButton
                  href="https://github.com/DebuggedPro/notchi"
                  className="btn-white"
                  onClick={handleGitHubClick}
                  external
                >
                  <GitHubIcon className="w-4 h-4" />
                  View on GitHub
                </InteractiveButton>
              </div>

              <p className="text-sm text-[#86868B] mt-6">
                Free and open source. macOS 14 Sonoma or later.
              </p>
            </motion.div>
          </motion.div>

          {/* 0.86s — Interactive MacBook NotchDemo */}
          <div className="relative mt-16 max-w-4xl mx-auto">
            <motion.div
              initial={{ opacity: 0, y: 36, scale: 0.97 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              transition={{ delay: 0.86, duration: 0.6, ease: [0.22, 1, 0.36, 1] }}
            >
              <NotchDemo />
            </motion.div>
            
            {/* Floating Mascot beside the demo */}
            <FloatingMascot className="hidden md:block right-0 md:-right-16 lg:-right-24 top-1/4" />
          </div>

          {/* Floating Dock Pill with Mascot */}
          <motion.div
            className="mt-12 flex max-w-full justify-center overflow-x-clip px-2"
            initial={{ opacity: 0, y: 30 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.5, delay: 0.5 }}
          >
            <div className="dock-pill max-w-full">
              {/* Mascot in dock */}
              <div className="dock-icon bg-gradient-to-br from-blue-100 to-purple-100 p-1">
                <Image
                  src="/brand/mascot/notchi-wave-160.webp"
                  alt="Notchi"
                  width={32}
                  height={32}
                  className="w-full h-full object-contain"
                />
              </div>
              {appIcons.slice(0, 5).map((app) => (
                <div key={app.name} className="dock-icon bg-gray-100 p-1.5" title={app.name}>
                  <Image
                    src={app.icon}
                    alt={app.name}
                    width={28}
                    height={28}
                    className="w-7 h-7 object-contain"
                  />
                </div>
              ))}
            </div>
          </motion.div>
        </div>
      </section>

      {/* ============================================
          APP MARQUEE - "Works with every app"
          ============================================ */}
      <section className="overflow-x-clip pt-4 pb-20 bg-white">
        <div className="section-container min-w-0">
          <div className="flex min-w-0 flex-col md:flex-row items-center gap-8">
            <p className="shrink-0 text-sm text-[#86868B] whitespace-nowrap">
              Works with every app on<br className="md:hidden" /> your Mac.
            </p>
            <div className="flex min-w-0 max-w-full items-center gap-6 overflow-x-auto pb-2 app-strip">
              {appIcons.map((app) => (
                <div key={app.name} className="app-strip-item">
                  <Image
                    src={app.icon}
                    alt={app.name}
                    width={24}
                    height={24}
                    className="w-6 h-6 object-contain"
                  />
                  <span>{app.name}</span>
                </div>
              ))}
            </div>
          </div>
        </div>
      </section>

      {/* ============================================
          COBALT BLUE SHOWCASE SECTION
          ============================================ */}
      <section className="relative isolate overflow-hidden rounded-b-[40px] max-md:rounded-b-[28px] bg-cobalt-gradient py-24">
        <div className="section-container relative z-10">
          <motion.div
            className="text-center mb-12"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-section-title text-white mb-4">
              The real Notchi
            </h2>
            <p className="text-white/80 text-lg max-w-xl mx-auto">
              Try the interactive v0.1.14 Clear iOS Liquid Glass menu — open CPU → Live to see the 20-app icon-ring grid, click Google Chrome to close a single profile, and jump into an active AI conversation from the AI tab.
            </p>
          </motion.div>

          {/* Real Notch Screenshots */}
          <div className="grid md:grid-cols-2 gap-8 max-w-4xl mx-auto">
            <motion.div
              className="text-center"
              initial={{ opacity: 0, x: -30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <div className="bg-black/20 rounded-2xl p-6 backdrop-blur-sm">
                <Image
                  src="/screenshots/notchi-notch-collapsed.png"
                  alt="Notchi collapsed"
                  width={500}
                  height={80}
                  className="w-full h-auto rounded-xl"
                />
              </div>
              <p className="text-white/70 text-sm mt-4">Collapsed — shows current app &amp; battery</p>
            </motion.div>

            <motion.div
              className="text-center"
              initial={{ opacity: 0, x: 30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <div className="bg-black/20 rounded-2xl p-6 backdrop-blur-sm">
                <Image
                  src="/screenshots/notchi-notch-expanded.png"
                  alt="Notchi expanded"
                  width={500}
                  height={200}
                  className="w-full h-auto rounded-xl"
                />
              </div>
              <p className="text-white/70 text-sm mt-4">Expanded — full dashboard with all widgets</p>
            </motion.div>
          </div>

          {/* Stats */}
          <div className="grid grid-cols-2 md:grid-cols-4 gap-6 mt-16 max-w-4xl mx-auto">
            {[
              { value: "20", label: "apps in the icon-ring grid" },
              { value: "24h", label: "& 7d app runtime tracking" },
              { value: "6", label: "active AI conversations" },
              { value: "0", label: "cloud uploads" },
            ].map((stat, i) => (
              <motion.div
                key={stat.label}
                className="bg-white/10 backdrop-blur-sm rounded-2xl p-6 text-center"
                initial={{ opacity: 0, y: 20 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: i * 0.1 }}
              >
                <div className="text-4xl font-bold text-white mb-2">{stat.value}</div>
                <div className="text-white/70 text-sm">{stat.label}</div>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* ============================================
          v0.1.14 FEATURE GALLERY
          ============================================ */}
      <section className="py-24 bg-white">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-14"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-sm text-[#86868B] mb-4">v0.1.14 in pictures</p>
            <h2 className="text-section-title mb-4">Every app, at a glance.</h2>
            <p className="text-body">
              The 20-app icon-ring grid, per-profile Chrome closing, active AI conversations, and the 24h runtime tracker.
            </p>
          </motion.div>
          <div className="grid gap-6 sm:grid-cols-2">
            {[
              { src: "/images/cpu-icon-ring-grid.png", title: "20-app circular icon-ring grid", desc: "CPU → Live: each running app logo sits inside its category-colored consumption ring with RAM and uptime." },
              { src: "/images/chrome-profile-close.png", title: "Close one Chrome profile", desc: "Click an app to open the Clear Glass inspector with Switch, Quit App, and Focus / Close for each profile or window." },
              { src: "/images/ai-conversations.png", title: "Active AI conversations", desc: "Live threads across Claude Code, Codex, Cursor, Ollama, ChatGPT, and Grok with one-click Open ↗." },
              { src: "/images/cpu-runtime-24h.png", title: "Live · 24h · 7d runtime", desc: "Hourly activity chart and per-app runtime for the last 24 hours and 7 days." },
            ].map((item, i) => (
              <motion.figure
                key={item.src}
                className="rounded-3xl bg-[#F8F8FA] p-5 sm:p-6"
                initial={{ opacity: 0, y: 24 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: i * 0.05 }}
              >
                <div
                  className="flex items-start justify-center overflow-hidden rounded-2xl px-4 pt-6"
                  style={{ background: "linear-gradient(150deg, #5AB8D8 0%, #9B90E0 50%, #E8C8D8 100%)" }}
                >
                  <Image
                    src={item.src}
                    alt={item.title}
                    width={1072}
                    height={1400}
                    className="h-auto w-full max-w-[420px] rounded-t-[22px]"
                  />
                </div>
                <figcaption className="mt-5">
                  <h3 className="text-[#1D1D1F] font-semibold text-lg">{item.title}</h3>
                  <p className="text-[#6E6E73] text-sm mt-1">{item.desc}</p>
                </figcaption>
              </motion.figure>
            ))}
          </div>
        </div>
      </section>

      {/* ============================================
          INSIDE NOTCHI - Section Header
          ============================================ */}
      <section className="scroll-mt-24 pt-24 bg-white">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-8"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-sm text-[#86868B] mb-4">Inside Notchi</p>
            <h2 className="text-section-title mb-4">
              Control, monitor,<br />follow through.
            </h2>
            <p className="text-body">
              Icon-ring CPU monitor, per-window controls, AI conversations, runtime charts, media, and Portal — all from the notch.
            </p>
          </motion.div>
        </div>
      </section>

      {/* ============================================
          HORIZONTAL SCROLLABLE FEATURE CARDS
          ============================================ */}
      <section className="py-16 bg-white overflow-hidden">
        <div className="px-6 md:px-10 lg:px-[72px]">
          <div className="flex max-w-full gap-6 overflow-x-auto pb-8 snap-x snap-mandatory scrollbar-hide" style={{ scrollbarWidth: 'none' }}>
            {/* Card 01: Corner Gestures */}
            <FeatureCard
              number="01"
              title="Corner Gestures"
              description="Close tabs, windows, and apps with a simple gesture. Move to any corner and swipe."
              badge="Live"
            >
              <CornerGesturesDemo />
            </FeatureCard>

            {/* Card 02: Media Controls */}
            <FeatureCard
              number="02"
              title="Now Playing"
              description="Full media controls from Apple Music and Spotify. Artwork, scrubber, and lyrics."
              badge="New"
            >
              <div className="feature-card-inner p-6">
                <Image
                  src="/screenshots/notchi-settings-media.png"
                  alt="Media settings"
                  width={400}
                  height={300}
                  className="w-full h-auto rounded-lg"
                />
              </div>
            </FeatureCard>

            {/* Card 03: Notchi Portal */}
            <FeatureCard
              number="03"
              title="Notchi Portal"
              description="Transfer photos, videos, and files from iPhone to Mac. Local network, no cloud."
              badge="New"
            >
              <PortalDemo />
            </FeatureCard>

            {/* Card 04: Settings */}
            <FeatureCard
              number="04"
              title="Fully Customizable"
              description="Configure every gesture, choose your appearance, and set up per-app equalizer curves."
            >
              <div className="feature-card-inner p-6">
                <Image
                  src="/screenshots/notchi-settings-gestures.png"
                  alt="Gestures settings"
                  width={400}
                  height={300}
                  className="w-full h-auto rounded-lg"
                />
              </div>
            </FeatureCard>
          </div>
        </div>
      </section>

      {/* ============================================
          BENTO GRID - More Features
          ============================================ */}
      <section className="py-24 bg-white">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-sm text-[#86868B] mb-4">New in v0.1.14</p>
            <h2 className="text-section-title mb-4">
              More than a notch.
            </h2>
            <p className="text-body">
              Crystal-clear iOS Liquid Glass by default (Obsidian in Settings), a 20-app circular icon-ring monitor, and per-profile Chrome controls.
            </p>
          </motion.div>

          <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-6">
            {[
              { icon: "/icons/bolt.png", title: "20-App Icon-Ring Grid", desc: "Up to 20 running apps, each logo inside a category-colored consumption ring with RAM and uptime." },
              { icon: "/icons/timer.png", title: "Live · 24h · 7d Runtime", desc: "Icon-first app runtime with stacked category charts for the last day and full week." },
              { icon: "/icons/robot.png", title: "Active AI Conversations", desc: "Current threads in Claude Code, Codex, Cursor, Ollama, ChatGPT, and Grok, with one-click Open ↗ to jump straight to that conversation." },
              { icon: "/icons/close.png", title: "Chrome Profiles & Windows", desc: "Click any app for a Clear Glass inspector with Switch and Quit App, plus Focus and Close for each Chrome profile or app window." },
              { icon: "/icons/battery.png", title: "Battery Status", desc: "Live percentage, charging indicator, Low Power Mode." },
              { icon: "/icons/weather.png", title: "Weather, No Popups", desc: "Open-Meteo weather with no API key, and zero unsolicited OS permission popups." },
              { icon: "/icons/equalizer.png", title: "5-Band Equalizer", desc: "Per-app EQ curves saved automatically." },
              { icon: "/icons/lock.png", title: "Lock Screen", desc: "Glass overlay with Touch ID, password, or Face ID." },
              { icon: "/icons/paint.png", title: "Clear iOS Liquid Glass", desc: "Crystal-clear translucent glass by default, with Obsidian mode in Settings." },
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
                  width={48}
                  height={48}
                  className="w-12 h-12 mb-4 object-contain"
                />
                <h4 className="text-[#1D1D1F] font-semibold text-lg mb-2">{feature.title}</h4>
                <p className="text-[#6E6E73] text-sm">{feature.desc}</p>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* ============================================
          WELCOME / SETUP SECTION
          ============================================ */}
      <section className="py-24 bg-[#F8F8FA]">
        <div className="section-container">
          <div className="grid lg:grid-cols-2 gap-12 items-center">
            <motion.div
              initial={{ opacity: 0, x: -30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <p className="text-sm text-[#86868B] mb-4">Getting started</p>
              <h2 className="text-section-title mb-6">
                Easy setup.<br />A habit by Friday.
              </h2>
              <p className="text-body mb-8">
                Download, grant Accessibility permission, and you&apos;re ready. The welcome screen guides you through everything.
              </p>
              <div className="space-y-4">
                {[
                  { text: "Download and open Notchi.app", icon: "/icons/download.png" },
                  { text: "Grant Accessibility for corner gestures", icon: "/icons/shield.png" },
                  { text: "Pair your iPhone with QR code (optional)", icon: "/icons/qr-code.png" },
                  { text: "Customize appearance and gestures", icon: "/icons/settings.png" },
                ].map((step, i) => (
                  <div key={i} className="flex items-center gap-3">
                    <div className="w-10 h-10 rounded-full bg-gradient-to-br from-blue-50 to-purple-50 flex items-center justify-center shadow-sm">
                      <Image
                        src={step.icon}
                        alt=""
                        width={24}
                        height={24}
                        className="w-6 h-6 object-contain"
                      />
                    </div>
                    <span className="text-[#1D1D1F]">{step.text}</span>
                  </div>
                ))}
              </div>
            </motion.div>

            <motion.div
              initial={{ opacity: 0, x: 30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <div className="bg-white rounded-3xl shadow-xl overflow-hidden max-w-sm mx-auto">
                <Image
                  src="/screenshots/notchi-welcome.png"
                  alt="Notchi welcome screen"
                  width={400}
                  height={500}
                  className="w-full h-auto"
                />
              </div>
            </motion.div>
          </div>
        </div>
      </section>

      {/* ============================================
          WAITLIST SECTION
          ============================================ */}
      <Waitlist />

      {/* ============================================
          FAQ SECTION
          ============================================ */}
      <section className="scroll-mt-24 py-28 max-md:py-20 bg-white">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-sm text-[#86868B] mb-4">FAQ</p>
            <h2 className="text-section-title mb-4">
              Questions, answered.
            </h2>
            <p className="text-body">
              Can&apos;t find what you&apos;re looking for? Open an issue on GitHub.
            </p>
          </motion.div>

          <div className="max-w-3xl mx-auto">
            <FAQ />
          </div>
        </div>
      </section>

      {/* ============================================
          DOWNLOAD SECTION
          ============================================ */}
      <section id="download" className="relative isolate scroll-mt-24 overflow-hidden py-28 bg-hero-gradient-short">
        <CloudLeft />
        <CloudRight />

        <div className="section-container relative z-10">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-12"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-sm text-[#86868B] mb-4">Download</p>
            <h2 className="text-section-title mb-4">
              Get Notchi.<br />Your notch, finally alive.
            </h2>
            <p className="text-body mb-8">
              Install it, grant Accessibility, hover on the notch and explore.
            </p>

            <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
              <MacDownloadButton className="btn-blue">
                <AppleIcon className="w-5 h-5 shrink-0" />
                Download for Mac
              </MacDownloadButton>
              <InteractiveButton
                href="https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-Portal-iOS.ipa"
                className="btn-white"
                onClick={handleGitHubClick}
                external
              >
                <AppleIcon className="w-5 h-5 shrink-0" />
                Get iPhone app
              </InteractiveButton>
            </div>

            <p className="text-sm text-[#86868B] mt-6">
              Free and open source. macOS 14+. iPhone app requires Xcode or Apple Configurator.
            </p>

            {/* Install Guide Link */}
            <div className="mt-8 max-w-md mx-auto">
              <InstallGuideCompact />
            </div>
          </motion.div>

          {/* Feature highlights with Mascot */}
          <div className="relative max-w-3xl mx-auto mt-16">
            {/* Mascot floating near download */}
            <motion.div
              className="absolute -right-4 md:-right-20 -top-20 z-20"
              initial={{ opacity: 0, scale: 0.8 }}
              whileInView={{ opacity: 1, scale: 1 }}
              viewport={{ once: true }}
              transition={{ delay: 0.3 }}
            >
              <motion.div
                animate={{
                  y: [0, -10, 0],
                  rotate: [0, 5, -5, 0],
                }}
                transition={{
                  duration: 4,
                  repeat: Infinity,
                  ease: "easeInOut",
                }}
              >
                <Image
                  src="/brand/mascot/notchi-wave-320.webp"
                  alt="Notchi mascot"
                  width={80}
                  height={80}
                  className="drop-shadow-xl"
                />
              </motion.div>
            </motion.div>

            <div className="grid md:grid-cols-3 gap-6">
              {[
                { icon: "/icons/music.png", text: "Media controls with lyrics" },
                { icon: "/icons/gesture.png", text: "Corner gestures to close" },
                { icon: "/icons/iphone.png", text: "iPhone file transfer" },
              ].map((item) => (
                <motion.div
                  key={item.text}
                  className="bg-white/80 backdrop-blur-sm rounded-2xl p-5 text-center"
                  initial={{ opacity: 0, y: 20 }}
                  whileInView={{ opacity: 1, y: 0 }}
                  viewport={{ once: true }}
                >
                  <Image
                    src={item.icon}
                    alt=""
                    width={40}
                    height={40}
                    className="w-10 h-10 mx-auto mb-2 object-contain"
                  />
                  <span className="text-sm text-[#1D1D1F]">{item.text}</span>
                </motion.div>
              ))}
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}

/* ============================================
   FEATURE CARD COMPONENT
   ============================================ */
function FeatureCard({
  number,
  title,
  description,
  badge,
  children,
}: {
  number: string;
  title: string;
  description: string;
  badge?: string;
  children: React.ReactNode;
}) {
  return (
    <motion.div
      className="flex-shrink-0 w-[340px] md:w-[400px] snap-start"
      initial={{ opacity: 0, y: 30 }}
      whileInView={{ opacity: 1, y: 0 }}
      viewport={{ once: true, margin: "-50px" }}
    >
      <div className="feature-card h-[420px] relative">
        {badge && (
          <div className={`absolute top-6 left-6 ${badge === "Live" ? "badge-live" : "badge-new"}`}>
            {badge}
          </div>
        )}
        <div className="h-[320px] flex items-center justify-center overflow-hidden">
          {children}
        </div>
      </div>
      <div className="feature-caption">
        <span className="feature-number">{number}</span>
        <div>
          <h3 className="feature-title">{title}</h3>
          <p className="feature-desc">{description}</p>
        </div>
      </div>
    </motion.div>
  );
}
