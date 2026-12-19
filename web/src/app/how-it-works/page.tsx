"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import Link from "next/link";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import { BadgeMascot } from "@/components/Mascot";
import { AppleIcon } from "@/components/AppleIcon";
import InstallGuideCard from "@/components/InstallGuideCard";
import { useDownloadModal, MACOS_DOWNLOAD_URL } from "@/lib/downloadModalContext";
import { playClickPop, playHoverTick } from "@/lib/sound";

function MacDownloadButton({ className, children }: { className: string; children: React.ReactNode }) {
  const { triggerDownload } = useDownloadModal();

  const handleClick = () => {
    playClickPop();
    triggerDownload(MACOS_DOWNLOAD_URL);
  };

  return (
    <motion.button
      className={className}
      onClick={handleClick}
      onMouseEnter={playHoverTick}
      whileHover={{ scale: 1.02 }}
      whileTap={{ scale: 0.98 }}
    >
      {children}
    </motion.button>
  );
}

const steps = [
  {
    number: "01",
    title: "Download and install",
    description: "Download Notchi.dmg, double-click to open it, and drag Notchi into Applications.",
    details: [
      "Right-click Notchi.app and choose Open to bypass Gatekeeper",
      "The app is ad-hoc signed and not notarized",
      "You only need to do this once",
    ],
    icon: "/icons/download.png",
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
    icon: "/icons/shield.png",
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
    icon: "/icons/iphone.png",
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
    icon: "/icons/paint.png",
  },
];

export default function HowItWorksPage() {
  return (
    <div className="relative">
      {/* Hero */}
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
              <span>How it works</span>
            </div>

            <h1 className="text-hero mb-6">
              One download<br />to start.
            </h1>

            <p className="text-body text-lg md:text-xl max-w-2xl mx-auto mb-10">
              Get started with Notchi in four simple steps. A habit by Friday.
            </p>
          </motion.div>
        </div>
      </section>

      {/* Steps */}
      <section className="py-24 bg-white">
        <div className="section-container">
          {steps.map((step, index) => (
            <motion.div
              key={step.number}
              className={`grid lg:grid-cols-2 gap-12 items-center ${index !== steps.length - 1 ? "mb-24" : ""}`}
              initial={{ opacity: 0, y: 30 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true, margin: "-100px" }}
              transition={{ duration: 0.5 }}
            >
              <div className={index % 2 === 1 ? "lg:order-2" : ""}>
                <div className="flex items-center gap-4 mb-4">
                  <span className="text-sm text-[#86868B]">{step.number}</span>
                  <Image
                    src={step.icon}
                    alt=""
                    width={48}
                    height={48}
                    className="w-12 h-12 object-contain"
                  />
                </div>
                <h2 className="text-section-title mb-4">{step.title}</h2>
                <p className="text-body mb-6">{step.description}</p>
                <ul className="space-y-3">
                  {step.details.map((detail, i) => (
                    <li key={i} className="flex items-start gap-3 text-[#6E6E73]">
                      <svg className="w-5 h-5 text-[#10B981] mt-0.5 flex-shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                        <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M5 13l4 4L19 7" />
                      </svg>
                      <span>{detail}</span>
                    </li>
                  ))}
                </ul>
              </div>

              <div className={index % 2 === 1 ? "lg:order-1" : ""}>
                {step.number === "01" && (
                  <div className="bg-white rounded-3xl shadow-xl overflow-hidden max-w-sm mx-auto">
                    <Image
                      src="/screenshots/notchi-welcome.png"
                      alt="Notchi welcome"
                      width={400}
                      height={500}
                      className="w-full h-auto"
                    />
                  </div>
                )}
                {step.number === "02" && (
                  <div className="bg-white rounded-3xl shadow-xl overflow-hidden">
                    <Image
                      src="/screenshots/notchi-settings-gestures.png"
                      alt="Gestures settings"
                      width={600}
                      height={400}
                      className="w-full h-auto"
                    />
                  </div>
                )}
                {step.number === "03" && (
                  <div className="bg-[#F8F8FA] rounded-3xl p-12 flex items-center justify-center">
                    <div className="text-center">
                      <div className="w-32 h-32 mx-auto mb-6 bg-white rounded-2xl shadow-lg flex items-center justify-center">
                        <span className="text-6xl">📱</span>
                      </div>
                      <p className="text-[#6E6E73] text-sm">Scan QR to pair</p>
                    </div>
                  </div>
                )}
                {step.number === "04" && (
                  <div className="bg-white rounded-3xl shadow-xl overflow-hidden">
                    <Image
                      src="/screenshots/notchi-settings-media.png"
                      alt="Media settings"
                      width={600}
                      height={400}
                      className="w-full h-auto"
                    />
                  </div>
                )}
              </div>
            </motion.div>
          ))}
        </div>
      </section>

      {/* Visual Guide - Using Corner Gestures */}
      <section className="py-24 bg-[#F8F8FA]">
        <div className="section-container">
          <motion.div
            className="text-center max-w-2xl mx-auto mb-16"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-section-title mb-4">
              Using corner gestures
            </h2>
            <p className="text-body">
              Move your pointer to any corner and trigger an action.
            </p>
          </motion.div>

          <div className="grid md:grid-cols-3 gap-6 max-w-4xl mx-auto">
            {[
              { icon: "/icons/hand-cursor.png", title: "Move to corner", desc: "Move your pointer inside a screen corner. This by itself does not trigger anything." },
              { icon: "/icons/swipe.png", title: "Trigger gesture", desc: "Two-finger swipe, scroll wheel, middle-click, or Option + left-click while in the corner." },
              { icon: "/icons/bolt.png", title: "Action runs", desc: "The notch briefly shows which action was triggered. Safe quitting respects unsaved changes." },
            ].map((step, i) => (
              <motion.div
                key={step.title}
                className="bg-white rounded-2xl p-6"
                initial={{ opacity: 0, y: 20 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: i * 0.1 }}
              >
                <Image
                  src={step.icon}
                  alt=""
                  width={48}
                  height={48}
                  className="w-12 h-12 mb-4 object-contain"
                />
                <h3 className="text-[#1D1D1F] font-semibold mb-2">{step.title}</h3>
                <p className="text-[#6E6E73] text-sm">{step.desc}</p>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* macOS Install Guide */}
      <section className="py-24 bg-white scroll-mt-20">
        <div className="section-container max-w-3xl">
          <motion.div
            className="text-center mb-8"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-section-title mb-4">
              macOS Installation Guide
            </h2>
            <p className="text-body">
              First time installing? Here&apos;s everything you need to know.
            </p>
          </motion.div>
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <InstallGuideCard showTitle={false} />
          </motion.div>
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
              <MacDownloadButton className="btn-blue">
                <AppleIcon className="w-5 h-5 shrink-0" />
                Download Notchi
              </MacDownloadButton>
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
