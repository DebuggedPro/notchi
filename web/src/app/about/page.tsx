"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import Link from "next/link";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import { BadgeMascot, InteractiveMascot } from "@/components/Mascot";
import { triggerMascotEvent } from "@/lib/mascotContext";
import { playClickPop, playHoverTick } from "@/lib/sound";

function AppleIcon({ className = "" }: { className?: string }) {
  return (
    <svg className={className} width="14" height="17" viewBox="0 0 14 17" fill="currentColor">
      <path d="M13.5 12.566c-.324.75-.714 1.44-1.172 2.072-.625.864-1.136 1.462-1.53 1.794-.612.546-1.268.826-1.97.842-.504 0-1.112-.143-1.82-.432-.71-.288-1.362-.431-1.958-.431-.625 0-1.295.143-2.012.431-.718.29-1.296.44-1.737.455-.673.028-1.344-.26-2.013-.866-.427-.363-.96-.986-1.6-1.869-.686-.943-1.25-2.036-1.692-3.282C.666 9.887.5 8.57.5 7.293c0-1.47.318-2.738.953-3.8.5-.853 1.165-1.526 1.998-2.02.833-.494 1.733-.746 2.702-.762.535 0 1.236.166 2.108.49.869.327 1.427.493 1.67.493.182 0 .8-.194 1.848-.58.99-.358 1.826-.507 2.513-.448 1.857.15 3.252.882 4.18 2.2-1.66 1.007-2.482 2.416-2.466 4.223.015 1.407.525 2.579 1.527 3.51.455.432.962.766 1.527 1.002-.122.356-.252.697-.39 1.024zM10.372.166c0 1.103-.403 2.133-1.206 3.085-.969 1.132-2.14 1.786-3.412 1.683a3.432 3.432 0 01-.026-.418c0-1.059.461-2.192 1.28-3.118.408-.47.928-.86 1.56-1.17.63-.307 1.226-.476 1.788-.507.016.148.016.297.016.445z" />
    </svg>
  );
}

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
      <section className="relative isolate overflow-hidden pt-[72px] bg-hero-gradient min-h-[80vh]">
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
                Debugged Pro &<br />Nitin Kanish
              </h2>
              <p className="text-body mb-6">
                Notchi is built by <strong>Debugged Pro</strong>, a full-stack AI and product engineering 
                studio focused on thoughtful, craft-first native macOS and AI tools.
              </p>
              <p className="text-body mb-8">
                Created by <strong>Nitin Kanish</strong>, who believes that great software should feel 
                invisible — doing its job perfectly without demanding your attention. The notch was always 
                prime real estate going to waste. Now it&apos;s not.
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
                <div className="bg-gradient-to-br from-blue-50 to-purple-50 rounded-3xl p-12 text-center">
                  <Image
                    src="/brand/notchi-symbol-primary.svg"
                    alt="Debugged Pro"
                    width={120}
                    height={120}
                    className="w-28 h-28 mx-auto mb-6"
                  />
                  <h3 className="text-2xl font-bold text-[#1D1D1F] mb-2">Debugged Pro</h3>
                  <p className="text-[#6E6E73]">Full-Stack AI & Product Studio</p>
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
                <AppleIcon className="w-4 h-5 shrink-0" />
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
