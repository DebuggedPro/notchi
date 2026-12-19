"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import Link from "next/link";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import { BadgeMascot } from "@/components/Mascot";

function AppleIcon({ className = "" }: { className?: string }) {
  return (
    <svg className={className} width="14" height="17" viewBox="0 0 14 17" fill="currentColor">
      <path d="M13.5 12.566c-.324.75-.714 1.44-1.172 2.072-.625.864-1.136 1.462-1.53 1.794-.612.546-1.268.826-1.97.842-.504 0-1.112-.143-1.82-.432-.71-.288-1.362-.431-1.958-.431-.625 0-1.295.143-2.012.431-.718.29-1.296.44-1.737.455-.673.028-1.344-.26-2.013-.866-.427-.363-.96-.986-1.6-1.869-.686-.943-1.25-2.036-1.692-3.282C.666 9.887.5 8.57.5 7.293c0-1.47.318-2.738.953-3.8.5-.853 1.165-1.526 1.998-2.02.833-.494 1.733-.746 2.702-.762.535 0 1.236.166 2.108.49.869.327 1.427.493 1.67.493.182 0 .8-.194 1.848-.58.99-.358 1.826-.507 2.513-.448 1.857.15 3.252.882 4.18 2.2-1.66 1.007-2.482 2.416-2.466 4.223.015 1.407.525 2.579 1.527 3.51.455.432.962.766 1.527 1.002-.122.356-.252.697-.39 1.024zM10.372.166c0 1.103-.403 2.133-1.206 3.085-.969 1.132-2.14 1.786-3.412 1.683a3.432 3.432 0 01-.026-.418c0-1.059.461-2.192 1.28-3.118.408-.47.928-.86 1.56-1.17.63-.307 1.226-.476 1.788-.507.016.148.016.297.016.445z" />
    </svg>
  );
}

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

      {/* CTA */}
      <section className="py-24 bg-white">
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
