"use client";

import { motion } from "framer-motion";
import Image from "next/image";
import { CloudLeft, CloudRight } from "@/components/Clouds";
import { BadgeMascot } from "@/components/Mascot";
import InstallGuideCard from "@/components/InstallGuideCard";

const sections = [
  {
    title: "Getting Started",
    icon: "/icons/rocket.png",
    items: [
      { title: "Install on macOS", href: "#install-macos" },
      { title: "Grant permissions", href: "#permissions" },
      { title: "First launch", href: "#first-launch" },
    ],
  },
  {
    title: "Notchi Portal",
    icon: "/icons/iphone.png",
    items: [
      { title: "Install on iPhone", href: "#install-ios" },
      { title: "Pair devices", href: "#pairing" },
      { title: "Transfer files", href: "#transfer" },
    ],
  },
  {
    title: "Troubleshooting",
    icon: "/icons/settings.png",
    items: [
      { title: "Gatekeeper", href: "#gatekeeper" },
      { title: "Accessibility", href: "#accessibility" },
    ],
  },
];

export default function DocsPage() {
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
              <span>Documentation</span>
            </div>

            <h1 className="text-hero mb-6">
              Everything you<br />need to know.
            </h1>

            <p className="text-body text-lg md:text-xl max-w-2xl mx-auto">
              Quick guides to install, configure, and troubleshoot Notchi.
            </p>
          </motion.div>
        </div>
      </section>

      {/* Quick links */}
      <section className="py-16 bg-white">
        <div className="section-container">
          <div className="grid md:grid-cols-3 gap-6">
            {sections.map((section, sectionIndex) => (
              <motion.div
                key={section.title}
                initial={{ opacity: 0, y: 20 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: sectionIndex * 0.1 }}
              >
                <div className="flex items-center gap-3 mb-4">
                  <Image
                    src={section.icon}
                    alt=""
                    width={32}
                    height={32}
                    className="w-8 h-8 object-contain"
                  />
                  <h2 className="text-[#1D1D1F] font-semibold">{section.title}</h2>
                </div>
                <div className="space-y-2">
                  {section.items.map((item) => (
                    <a
                      key={item.title}
                      href={item.href}
                      className="block bg-[#F8F8FA] rounded-xl p-4 hover:bg-[#F0F0F2] transition-colors"
                    >
                      <span className="text-[#1D1D1F] font-medium">{item.title}</span>
                    </a>
                  ))}
                </div>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* Install macOS */}
      <section id="install-macos" className="py-16 bg-[#F8F8FA] scroll-mt-20">
        <div className="section-container max-w-3xl">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-2xl font-bold text-[#1D1D1F] mb-6">Install on macOS</h2>
            <InstallGuideCard />
          </motion.div>
        </div>
      </section>

      {/* First Launch */}
      <section id="first-launch" className="py-16 bg-white scroll-mt-20">
        <div className="section-container max-w-4xl">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-2xl font-bold text-[#1D1D1F] mb-6">First launch</h2>
            <div className="grid md:grid-cols-2 gap-8 items-start">
              <div className="bg-[#F8F8FA] rounded-2xl p-6">
                <p className="text-[#6E6E73] mb-4">
                  On first launch, Notchi shows a friendly welcome screen that guides you through setup:
                </p>
                <ul className="space-y-2 text-[#6E6E73]">
                  <li className="flex items-start gap-2">
                    <span className="text-[#10B981]">✓</span>
                    <span>Choose your preferred appearance</span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-[#10B981]">✓</span>
                    <span>Configure notch behavior and triggers</span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-[#10B981]">✓</span>
                    <span>Grant permissions if needed</span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-[#10B981]">✓</span>
                    <span>Pair your iPhone for Notchi Portal</span>
                  </li>
                </ul>
              </div>
              <div className="bg-white rounded-3xl shadow-xl overflow-hidden max-w-xs mx-auto">
                <Image
                  src="/screenshots/notchi-welcome.png"
                  alt="Notchi welcome screen"
                  width={320}
                  height={400}
                  className="w-full h-auto"
                />
              </div>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Permissions */}
      <section id="permissions" className="py-16 bg-[#F8F8FA] scroll-mt-20">
        <div className="section-container max-w-4xl">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-2xl font-bold text-[#1D1D1F] mb-6">Grant permissions</h2>
            <div className="grid md:grid-cols-2 gap-8 items-start">
              <div className="bg-white rounded-2xl p-6">
                <h3 className="text-[#1D1D1F] font-medium mb-3">Accessibility</h3>
                <p className="text-[#6E6E73] mb-4 text-sm">
                  Accessibility permission is needed for corner gestures that close tabs or windows, minimize windows, or dismiss dialogs. Quitting or hiding an app does not need this permission.
                </p>
                <ol className="space-y-2 text-[#6E6E73] text-sm">
                  <li>1. Open <strong>Settings → Gestures → Open Accessibility Settings</strong> in Notchi</li>
                  <li>2. Turn on <strong>Notchi</strong> under Privacy & Security → Accessibility</li>
                </ol>
              </div>
              <div className="bg-white rounded-3xl shadow-xl overflow-hidden">
                <Image
                  src="/screenshots/notchi-settings-gestures.png"
                  alt="Gestures settings"
                  width={600}
                  height={400}
                  className="w-full h-auto"
                />
              </div>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Install iOS */}
      <section id="install-ios" className="py-16 bg-white scroll-mt-20">
        <div className="section-container max-w-3xl">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-2xl font-bold text-[#1D1D1F] mb-6">Install on iPhone</h2>
            <div className="bg-[#FFF8E6] border border-[#FFCC00]/20 rounded-2xl p-4 mb-6">
              <p className="text-[#92400E] text-sm">
                <strong>Note:</strong> The IPA is development-signed with the Debugged Pro team and only installs on registered devices. For other iPhones, build from source with your own Apple ID.
              </p>
            </div>

            <div className="bg-[#F8F8FA] rounded-2xl p-6 space-y-6">
              <div>
                <h3 className="text-[#1D1D1F] font-medium mb-3">Using Xcode</h3>
                <ol className="space-y-2 text-[#6E6E73] text-sm">
                  <li>1. Connect your iPhone to your Mac</li>
                  <li>2. Open <strong>Window → Devices and Simulators</strong> in Xcode</li>
                  <li>3. Select your iPhone and drag <code className="bg-white px-1.5 py-0.5 rounded">Notchi-Portal-iOS.ipa</code> onto the Installed Apps list</li>
                </ol>
              </div>

              <div>
                <h3 className="text-[#1D1D1F] font-medium mb-3">Using Apple Configurator</h3>
                <ol className="space-y-2 text-[#6E6E73] text-sm">
                  <li>1. Connect your iPhone and open Apple Configurator</li>
                  <li>2. Drag <code className="bg-white px-1.5 py-0.5 rounded">Notchi-Portal-iOS.ipa</code> onto your device</li>
                </ol>
              </div>

              <div>
                <h3 className="text-[#1D1D1F] font-medium mb-3">Trust the developer</h3>
                <p className="text-[#6E6E73] text-sm">
                  If iOS asks you to trust the developer, go to <strong>Settings → General → VPN & Device Management</strong> and trust the Debugged Pro team.
                </p>
              </div>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Pairing */}
      <section id="pairing" className="py-16 bg-[#F8F8FA] scroll-mt-20">
        <div className="section-container max-w-3xl">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-2xl font-bold text-[#1D1D1F] mb-6">Pair devices</h2>
            <div className="bg-white rounded-2xl p-6">
              <ol className="space-y-6">
                {[
                  { title: "Same network", desc: "Make sure both your iPhone and Mac are on the same Wi-Fi network." },
                  { title: "Show QR on Mac", desc: "Open Notchi → Settings → Portal on your Mac to see the pairing QR code." },
                  { title: "Scan on iPhone", desc: "Open Notchi Portal on your iPhone and scan the QR code." },
                  { title: "Approve on Mac", desc: "The Mac asks before a new phone can connect. Approve the connection." },
                ].map((step, i) => (
                  <li key={step.title} className="flex items-start gap-4">
                    <span className="w-8 h-8 rounded-full bg-[#3B82F6] text-white text-sm font-medium flex items-center justify-center flex-shrink-0">{i + 1}</span>
                    <div>
                      <p className="text-[#1D1D1F] font-medium">{step.title}</p>
                      <p className="text-[#6E6E73] text-sm mt-1">{step.desc}</p>
                    </div>
                  </li>
                ))}
              </ol>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Troubleshooting: Gatekeeper */}
      <section id="gatekeeper" className="py-16 bg-white scroll-mt-20">
        <div className="section-container max-w-3xl">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-2xl font-bold text-[#1D1D1F] mb-6">Troubleshooting: Gatekeeper</h2>
            <div className="bg-[#F8F8FA] rounded-2xl p-6 space-y-6">
              <div>
                <h3 className="text-[#1D1D1F] font-medium mb-3">
                  &quot;Notchi&quot; Not Opened — macOS shows a warning popup
                </h3>
                <p className="text-[#6E6E73] mb-4 text-sm">
                  This happens because Notchi is ad-hoc signed for early access testing and not yet notarized with Apple. This is <strong>completely normal</strong> for indie and open-source macOS apps.
                </p>
                <div className="bg-white rounded-xl p-4">
                  <p className="text-[#1D1D1F] font-medium mb-3 text-sm">To open Notchi:</p>
                  <ol className="space-y-2 text-[#6E6E73] text-sm">
                    <li>1. Click <strong className="text-[#1D1D1F]">Done</strong> on the popup</li>
                    <li>2. Open <strong className="text-[#1D1D1F]">System Settings → Privacy & Security</strong></li>
                    <li>3. Scroll to the bottom and click <strong className="text-[#1D1D1F]">Open Anyway</strong> next to <code className="bg-[#F8F8FA] px-1.5 py-0.5 rounded">&quot;Notchi&quot; was blocked</code></li>
                    <li>4. Click <strong className="text-[#1D1D1F]">Open</strong> to launch Notchi</li>
                  </ol>
                  <p className="text-[#86868B] mt-3 text-sm italic">
                    You only need to do this once. After that, macOS remembers your choice.
                  </p>
                </div>
              </div>

              <div>
                <h3 className="text-[#1D1D1F] font-medium mb-3">
                  Alternative: Terminal command
                </h3>
                <p className="text-[#6E6E73] mb-3 text-sm">
                  You can also remove the quarantine flag using Terminal:
                </p>
                <div className="bg-[#1D1D1F] rounded-lg p-3">
                  <code className="text-[#10B981] text-sm font-mono">
                    xattr -cr /Applications/Notchi.app
                  </code>
                </div>
                <p className="text-[#86868B] mt-2 text-xs italic">
                  Or <code className="bg-white px-1 py-0.5 rounded">xattr -cr ~/Downloads/Notchi.app</code> if opening from Downloads.
                </p>
              </div>

              <div className="bg-gradient-to-r from-[#10B981]/10 to-[#3B82F6]/10 rounded-xl p-4 border border-[#10B981]/20">
                <p className="text-[#1D1D1F] font-medium mb-2 text-sm">Is Notchi safe?</p>
                <p className="text-[#6E6E73] text-sm">
                  Yes! Notchi is <strong className="text-[#1D1D1F]">100% open source</strong>, runs <strong className="text-[#1D1D1F]">100% locally</strong> on your Mac, collects <strong className="text-[#1D1D1F]">zero telemetry</strong>, and never uploads your files or screen data. Every line of code is inspectable on{" "}
                  <a href="https://github.com/DebuggedPro/notchi" target="_blank" rel="noopener noreferrer" className="text-[#3B82F6] hover:underline">GitHub</a>.
                </p>
              </div>
            </div>
          </motion.div>
        </div>
      </section>

      {/* CTA */}
      <section className="py-16 bg-[#F8F8FA]">
        <div className="section-container text-center">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-[#6E6E73] mb-4">Have more questions?</p>
            <a
              href="https://github.com/DebuggedPro/notchi/issues"
              target="_blank"
              rel="noopener noreferrer"
              className="btn-white inline-flex"
            >
              Open an issue on GitHub
            </a>
          </motion.div>
        </div>
      </section>
    </div>
  );
}
