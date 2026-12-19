"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import Link from "next/link";
import { SettingsScreenshot } from "@/components/ScreenshotFrame";

const steps = [
  {
    number: "01",
    title: "Download and install",
    description: "Download Notchi-macOS.zip, unzip it, and move Notchi.app to your Applications folder.",
    details: [
      "Right-click Notchi.app and choose Open to bypass Gatekeeper",
      "The app is ad-hoc signed and not notarized",
      "You only need to do this once",
    ],
    icon: "📥",
  },
  {
    number: "02",
    title: "Grant Accessibility",
    description: "For corner gestures that close tabs or windows, Notchi needs Accessibility permission.",
    details: [
      "Open Settings → Gestures → Open Accessibility Settings",
      "Turn on Notchi under Privacy & Security → Accessibility",
      "Quitting or hiding apps does not need this permission",
    ],
    icon: "🔐",
  },
  {
    number: "03",
    title: "Pair your iPhone",
    description: "Install Notchi Portal on your iPhone and scan the QR code from Notchi on your Mac.",
    details: [
      "Both devices should be on the same Wi-Fi network",
      "Open Notchi → Settings → Portal on your Mac",
      "Scan the QR code with the Notchi Portal app",
    ],
    icon: "📱",
  },
  {
    number: "04",
    title: "Customize your notch",
    description: "Configure the notch dashboard, corner gestures, equalizer, and appearance to your liking.",
    details: [
      "Choose Liquid Glass, Light, or Dark appearance",
      "Set custom actions for each screen corner",
      "Configure per-app equalizer curves",
    ],
    icon: "🎨",
  },
];

export default function HowItWorksPage() {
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
              How it works
            </h1>
            <p className="text-body text-lg">
              Get started with Notchi in four simple steps.
            </p>
          </motion.div>
        </div>
      </section>

      {/* Steps with Screenshots */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-5xl mx-auto px-6">
          {steps.map((step, index) => (
            <motion.div
              key={step.number}
              className={`${index !== steps.length - 1 ? "mb-24" : ""}`}
              initial={{ opacity: 0, y: 30 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true, margin: "-100px" }}
              transition={{ duration: 0.5 }}
            >
              <div className="flex flex-col md:flex-row gap-8 mb-8">
                {/* Number and icon */}
                <div className="flex-shrink-0 flex md:flex-col items-center md:items-start gap-4">
                  <span className="feature-number">{step.number}</span>
                  <span className="text-4xl">{step.icon}</span>
                </div>

                {/* Content */}
                <div className="flex-1">
                  <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-3">
                    {step.title}
                  </h2>
                  <p className="text-body mb-4">
                    {step.description}
                  </p>
                  <ul className="space-y-2">
                    {step.details.map((detail, i) => (
                      <li key={i} className="flex items-start gap-3 text-[var(--color-text-secondary)]">
                        <svg className="w-5 h-5 text-green-500 mt-0.5 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                          <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
                        </svg>
                        <span>{detail}</span>
                      </li>
                    ))}
                  </ul>
                </div>
              </div>

              {/* Step-specific screenshots */}
              {step.number === "01" && (
                <motion.div
                  className="md:ml-20"
                  initial={{ opacity: 0, y: 20 }}
                  whileInView={{ opacity: 1, y: 0 }}
                  viewport={{ once: true }}
                >
                  <div className="card-elevated overflow-hidden max-w-sm">
                    <Image
                      src="/screenshots/notchi-welcome.png"
                      alt="Notchi welcome screen"
                      width={400}
                      height={500}
                      className="w-full h-auto"
                    />
                  </div>
                  <p className="mt-3 text-sm text-[var(--color-text-secondary)]">
                    Welcome screen guides you through setup
                  </p>
                </motion.div>
              )}

              {step.number === "02" && (
                <motion.div
                  className="md:ml-20"
                  initial={{ opacity: 0, y: 20 }}
                  whileInView={{ opacity: 1, y: 0 }}
                  viewport={{ once: true }}
                >
                  <SettingsScreenshot
                    src="/screenshots/notchi-settings-gestures.png"
                    alt="Notchi Gestures settings"
                    title="Gestures Settings"
                    description="Configure trigger methods, corner zone size, and choose custom actions."
                  />
                </motion.div>
              )}

              {step.number === "04" && (
                <motion.div
                  className="md:ml-20"
                  initial={{ opacity: 0, y: 20 }}
                  whileInView={{ opacity: 1, y: 0 }}
                  viewport={{ once: true }}
                >
                  <SettingsScreenshot
                    src="/screenshots/notchi-settings-media.png"
                    alt="Notchi Media settings"
                    title="Media Settings"
                    description="Choose music source, enable synced lyrics, and configure per-app EQ curves."
                  />
                </motion.div>
              )}
            </motion.div>
          ))}
        </div>
      </section>

      {/* Visual Guide */}
      <section className="py-24 bg-[var(--color-bg-secondary)]">
        <div className="max-w-6xl mx-auto px-6">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-3xl md:text-4xl text-[var(--color-text-primary)] mb-4">
              Using corner gestures
            </h2>
            <p className="text-body">
              Move your pointer to any corner and trigger an action.
            </p>
          </motion.div>

          <div className="grid md:grid-cols-3 gap-6">
            <motion.div
              className="card p-6"
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
            >
              <div className="w-12 h-12 rounded-xl bg-[var(--color-accent-soft)] flex items-center justify-center mb-4">
                <span className="text-xl">1️⃣</span>
              </div>
              <h3 className="text-[var(--color-text-primary)] font-semibold mb-2">Move to corner</h3>
              <p className="text-[var(--color-text-secondary)] text-sm">
                Move your pointer inside a screen corner. This by itself does not trigger anything.
              </p>
            </motion.div>

            <motion.div
              className="card p-6"
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ delay: 0.1 }}
            >
              <div className="w-12 h-12 rounded-xl bg-[var(--color-accent-soft)] flex items-center justify-center mb-4">
                <span className="text-xl">2️⃣</span>
              </div>
              <h3 className="text-[var(--color-text-primary)] font-semibold mb-2">Trigger gesture</h3>
              <p className="text-[var(--color-text-secondary)] text-sm">
                Two-finger swipe, scroll wheel, middle-click, or Option + left-click while in the corner.
              </p>
            </motion.div>

            <motion.div
              className="card p-6"
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ delay: 0.2 }}
            >
              <div className="w-12 h-12 rounded-xl bg-[var(--color-accent-soft)] flex items-center justify-center mb-4">
                <span className="text-xl">3️⃣</span>
              </div>
              <h3 className="text-[var(--color-text-primary)] font-semibold mb-2">Action runs</h3>
              <p className="text-[var(--color-text-secondary)] text-sm">
                The notch briefly shows which action was triggered. Safe quitting respects unsaved changes.
              </p>
            </motion.div>
          </div>
        </div>
      </section>

      {/* CTA */}
      <section className="py-24 bg-[var(--color-bg-primary)]">
        <div className="max-w-4xl mx-auto px-6 text-center">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-3xl md:text-4xl text-[var(--color-text-primary)] mb-4">
              Ready to get started?
            </h2>
            <p className="text-body mb-8 max-w-lg mx-auto">
              Download Notchi for free and transform your MacBook notch.
            </p>
            <div className="flex flex-col sm:flex-row items-center justify-center gap-4">
              <Link href="/#download" className="btn-primary">
                Download Notchi
              </Link>
              <Link href="/docs" className="btn-secondary">
                Read the docs
              </Link>
            </div>
          </motion.div>
        </div>
      </section>
    </div>
  );
}
