"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import Link from "next/link";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import { BadgeMascot, InteractiveMascot } from "@/components/Mascot";
import { triggerMascotEvent } from "@/lib/mascotContext";
import { playClickPop, playHoverTick } from "@/lib/sound";
import { AppleIcon } from "@/components/AppleIcon";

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

const corePrinciples = [
  {
    icon: "/icons/heart.png",
    title: "100% Open Source & Free Forever",
    description: "MIT-licensed, zero subscriptions, zero paywalls. Community-driven on GitHub. Notchi will always be free because we believe great tools should be accessible to everyone.",
  },
  {
    icon: "/icons/swift.png",
    title: "Native macOS Craft",
    description: "Built entirely in Swift & SwiftUI for instant 120Hz fluidity and a tiny memory footprint. No bloated Electron wrapper — just pure, native macOS performance.",
  },
  {
    icon: "/icons/shield.png",
    title: "Privacy First",
    description: "Runs locally on your Mac with zero tracking and zero telemetry. Your data never leaves your device. We don't collect anything because we don't need to.",
  },
  {
    icon: "/icons/sparkles.png",
    title: "Delightful Micro-Interactions",
    description: "Sound design, smooth springs, and an interactive mascot that responds to your actions. Every detail is crafted to make your Mac feel more alive.",
  },
];

export default function AboutPage() {
  const handleDownloadClick = () => {
    triggerMascotEvent("jump");
  };

  const handleGitHubClick = () => {
    triggerMascotEvent("wave");
  };

  return (
    <div className="relative">
      {/* Hero Section */}
      <section className="relative isolate overflow-hidden pt-[88px] md:pt-[96px] bg-hero-gradient min-h-[80vh]">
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
              <span>About Notchi</span>
            </div>

            <h1 className="text-hero mb-6">
              Turning wasted space<br />into calm productivity.
            </h1>

            <p className="text-body text-lg md:text-xl max-w-2xl mx-auto mb-10">
              The MacBook notch was always there, doing nothing. We thought it deserved better. 
              Notchi transforms that black cutout into a fast, native macOS companion that stays 
              out of your way until you need it.
            </p>

            <div className="flex justify-center mb-12">
              <Image
                src="/brand/notchi-stacked-primary.svg"
                alt="Notchi"
                width={180}
                height={80}
                className="h-20 w-auto"
              />
            </div>
          </motion.div>
        </div>
      </section>

      {/* Who Built It Section */}
      <section className="py-24 bg-white">
        <div className="section-container">
          <div className="grid lg:grid-cols-2 gap-16 items-center">
            <motion.div
              initial={{ opacity: 0, x: -30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <p className="text-sm text-[#86868B] mb-4">Who built it</p>
              <h2 className="text-section-title mb-6">
                Debugged Pro<br />Private Limited
              </h2>
              <p className="text-body mb-6">
                Notchi is built by <strong>Debugged Pro Private Limited</strong>, a full-stack AI and 
                product engineering studio focused on thoughtful, craft-first native macOS and AI tools.
              </p>
              <p className="text-body mb-8">
                We believe that great software should feel invisible — doing its job perfectly without 
                demanding your attention. The notch was always prime real estate going to waste. Now it&apos;s not.
              </p>

              <div className="flex flex-wrap gap-4">
                <div className="flex items-center gap-3 bg-[#F8F8FA] rounded-full px-5 py-2.5">
                  <Image
                    src="/icons/studio.png"
                    alt=""
                    width={24}
                    height={24}
                    className="w-6 h-6 object-contain"
                  />
                  <span className="text-sm font-medium text-[#1D1D1F]">Product Engineering</span>
                </div>
                <div className="flex items-center gap-3 bg-[#F8F8FA] rounded-full px-5 py-2.5">
                  <Image
                    src="/icons/ai.png"
                    alt=""
                    width={24}
                    height={24}
                    className="w-6 h-6 object-contain"
                  />
                  <span className="text-sm font-medium text-[#1D1D1F]">AI Tools</span>
                </div>
                <div className="flex items-center gap-3 bg-[#F8F8FA] rounded-full px-5 py-2.5">
                  <Image
                    src="/icons/macbook.png"
                    alt=""
                    width={24}
                    height={24}
                    className="w-6 h-6 object-contain"
                  />
                  <span className="text-sm font-medium text-[#1D1D1F]">Native macOS</span>
                </div>
              </div>
            </motion.div>

            <motion.div
              initial={{ opacity: 0, x: 30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
              className="flex justify-center"
            >
              <div className="relative">
                <div className="bg-gradient-to-br from-sky-50 via-blue-50 to-orange-50/40 backdrop-blur-sm rounded-3xl p-12 text-center shadow-sm border border-white/60">
                  <Image
                    src="/brand/notchi-symbol-primary.svg"
                    alt="Debugged Pro Private Limited"
                    width={120}
                    height={120}
                    className="w-28 h-28 mx-auto mb-6"
                  />
                  <h3 className="text-2xl font-bold text-[#1D1D1F] mb-2">Debugged Pro Private Limited</h3>
                  <p className="text-[#6E6E73]">Full-Stack AI & Product Engineering Studio</p>
                </div>
              </div>
            </motion.div>
          </div>
        </div>
      </section>

      {/* Product Creators Section */}
      <section className="py-20 bg-[#F8F8FA]">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-12"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-sm text-[#86868B] mb-4">Product Creators</p>
            <h2 className="text-section-title mb-4">
              The minds behind Notchi.
            </h2>
            <p className="text-body">
              Crafted with care by the team at Debugged Pro Private Limited.
            </p>
          </motion.div>

          <div className="max-w-2xl mx-auto">
            <motion.div
              className="bg-gradient-to-br from-sky-50/80 via-white to-orange-50/50 backdrop-blur-sm rounded-3xl p-8 md:p-10 shadow-sm border border-white/60"
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
            >
              <div className="grid md:grid-cols-2 gap-8">
                {/* Sheshank Jamwal */}
                <div className="flex flex-col items-center text-center">
                  <div className="w-20 h-20 rounded-full bg-gradient-to-br from-sky-100 to-blue-200 flex items-center justify-center mb-4 shadow-sm border-2 border-white">
                    <span className="text-2xl font-bold text-sky-600">SJ</span>
                  </div>
                  <h3 className="text-lg font-semibold text-[#1D1D1F] mb-1">Sheshank Jamwal</h3>
                  <p className="text-sm text-[#6E6E73] mb-3">Product Creator</p>
                  <div className="flex items-center gap-2 bg-white/80 rounded-full px-4 py-1.5 shadow-sm">
                    <Image
                      src="/icons/studio.png"
                      alt=""
                      width={16}
                      height={16}
                      className="w-4 h-4 object-contain"
                    />
                    <span className="text-xs text-[#86868B]">at Debugged Pro Private Limited</span>
                  </div>
                </div>

                {/* Nitin Kanish */}
                <div className="flex flex-col items-center text-center">
                  <div className="w-20 h-20 rounded-full bg-gradient-to-br from-orange-100 to-amber-200 flex items-center justify-center mb-4 shadow-sm border-2 border-white">
                    <span className="text-2xl font-bold text-orange-600">NK</span>
                  </div>
                  <h3 className="text-lg font-semibold text-[#1D1D1F] mb-1">Nitin Kanish</h3>
                  <p className="text-sm text-[#6E6E73] mb-3">Product Creator</p>
                  <div className="flex items-center gap-2 bg-white/80 rounded-full px-4 py-1.5 shadow-sm">
                    <Image
                      src="/icons/studio.png"
                      alt=""
                      width={16}
                      height={16}
                      className="w-4 h-4 object-contain"
                    />
                    <span className="text-xs text-[#86868B]">at Debugged Pro Private Limited</span>
                  </div>
                </div>
              </div>
            </motion.div>
          </div>
        </div>
      </section>

      {/* Core Principles Section */}
      <section className="py-24 bg-[#F8F8FA]">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-sm text-[#86868B] mb-4">What we believe</p>
            <h2 className="text-section-title mb-4">
              Core principles.
            </h2>
            <p className="text-body">
              Every decision we make is guided by these values.
            </p>
          </motion.div>

          <div className="grid md:grid-cols-2 gap-6 max-w-4xl mx-auto">
            {corePrinciples.map((principle, i) => (
              <motion.div
                key={principle.title}
                className="bg-white rounded-2xl p-8 shadow-sm"
                initial={{ opacity: 0, y: 20 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: i * 0.1 }}
              >
                <Image
                  src={principle.icon}
                  alt=""
                  width={56}
                  height={56}
                  className="w-14 h-14 mb-5 object-contain"
                />
                <h3 className="text-[#1D1D1F] font-semibold text-lg mb-3">{principle.title}</h3>
                <p className="text-[#6E6E73] leading-relaxed">{principle.description}</p>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* Open Source Section */}
      <section className="py-24 bg-white">
        <div className="section-container">
          <div className="grid lg:grid-cols-2 gap-12 items-center">
            <motion.div
              initial={{ opacity: 0, x: -30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <div className="flex items-center gap-4 mb-6">
                <Image
                  src="/icons/github.png"
                  alt=""
                  width={48}
                  height={48}
                  className="w-12 h-12 object-contain"
                />
                <p className="text-sm text-[#86868B]">Open Source</p>
              </div>
              <h2 className="text-section-title mb-6">
                Built in the open.<br />Community-driven.
              </h2>
              <p className="text-body mb-6">
                Notchi is fully open source under the MIT license. You can read every line of code, 
                contribute features, report bugs, or fork it to build your own version.
              </p>
              <p className="text-body mb-8">
                We believe in transparency. When software runs on your computer, you should be able to 
                verify exactly what it does. That&apos;s why we develop in the open.
              </p>

              <div className="flex flex-col sm:flex-row gap-4">
                <InteractiveButton
                  href="https://github.com/DebuggedPro/notchi"
                  className="btn-blue"
                  onClick={handleGitHubClick}
                  external
                >
                  <GitHubIcon className="w-5 h-5" />
                  Star on GitHub
                </InteractiveButton>
                <InteractiveButton
                  href="https://github.com/DebuggedPro/notchi/issues"
                  className="btn-white"
                  external
                >
                  Report an Issue
                </InteractiveButton>
              </div>
            </motion.div>

            <motion.div
              initial={{ opacity: 0, x: 30 }}
              whileInView={{ opacity: 1, x: 0 }}
              viewport={{ once: true }}
            >
              <div className="bg-[#1A1A1A] rounded-3xl p-8 text-center">
                <div className="font-mono text-left text-sm text-white/70 mb-6 bg-black/30 rounded-xl p-4 overflow-x-auto">
                  <pre>{`git clone https://github.com/DebuggedPro/notchi.git
cd notchi
open Notchi.xcworkspace`}</pre>
                </div>
                <div className="grid grid-cols-3 gap-4 text-center">
                  <div>
                    <div className="text-3xl font-bold text-white mb-1">MIT</div>
                    <div className="text-white/50 text-xs">License</div>
                  </div>
                  <div>
                    <div className="text-3xl font-bold text-white mb-1">Swift</div>
                    <div className="text-white/50 text-xs">Language</div>
                  </div>
                  <div>
                    <div className="text-3xl font-bold text-white mb-1">100%</div>
                    <div className="text-white/50 text-xs">Native</div>
                  </div>
                </div>
              </div>
            </motion.div>
          </div>
        </div>
      </section>

      {/* Interactive Mascot Section */}
      <section className="py-24 bg-[#F8F8FA]">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-sm text-[#86868B] mb-4">Say hello</p>
            <h2 className="text-section-title mb-4">
              Meet the mascot.
            </h2>
            <p className="text-body mb-12">
              Click to trigger reactions, hover for more options, or tap the orb for a celebration!
            </p>

            <div className="flex justify-center mb-12">
              <InteractiveMascot />
            </div>

            <p className="text-sm text-[#86868B]">
              Try: wave, jump, spin, nod, celebrate
            </p>
          </motion.div>
        </div>
      </section>

      {/* CTA Section */}
      <section className="relative isolate overflow-hidden py-28 bg-hero-gradient-short">
        <CloudLeft />
        <CloudRight />

        <div className="section-container relative z-10">
          <motion.div
            className="text-center max-w-2xl mx-auto"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-section-title mb-4">
              Ready to get started?
            </h2>
            <p className="text-body mb-8">
              Download Notchi for free and transform your MacBook notch.
            </p>

            <div className="flex flex-col sm:flex-row items-center justify-center gap-4 mb-8">
              <InteractiveButton
                href="/#download"
                className="btn-blue"
                onClick={handleDownloadClick}
              >
                <AppleIcon className="w-5 h-5 shrink-0" />
                Download for Mac
              </InteractiveButton>
              <InteractiveButton
                href="https://github.com/DebuggedPro/notchi"
                className="btn-white"
                onClick={handleGitHubClick}
                external
              >
                <GitHubIcon className="w-4 h-4" />
                View on GitHub
              </InteractiveButton>
              <InteractiveButton
                href="/#waitlist"
                className="btn-white"
              >
                Join Early Access
              </InteractiveButton>
            </div>

            <p className="text-sm text-[#86868B]">
              Free and open source. macOS 14 Sonoma or later.
            </p>
          </motion.div>
        </div>
      </section>
    </div>
  );
}
