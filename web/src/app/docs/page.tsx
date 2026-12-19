"use client";

import { motion } from "framer-motion";
import Image from "next/image";

const sections = [
  {
    title: "Getting Started",
    items: [
      {
        title: "Install on macOS",
        description: "Download, install, and bypass Gatekeeper for Notchi.",
        href: "#install-macos",
      },
      {
        title: "Grant permissions",
        description: "Accessibility permission for corner gestures.",
        href: "#permissions",
      },
      {
        title: "First launch",
        description: "The welcome screen and initial setup.",
        href: "#first-launch",
      },
    ],
  },
  {
    title: "Notchi Portal",
    items: [
      {
        title: "Install on iPhone",
        description: "Install the iOS companion app via Xcode or Apple Configurator.",
        href: "#install-ios",
      },
      {
        title: "Pair devices",
        description: "QR code pairing over local Wi-Fi.",
        href: "#pairing",
      },
      {
        title: "Transfer files",
        description: "Send photos, videos, and files between devices.",
        href: "#transfer",
      },
    ],
  },
  {
    title: "Troubleshooting",
    items: [
      {
        title: "Gatekeeper",
        description: "macOS says it cannot verify the app.",
        href: "#gatekeeper",
      },
      {
        title: "Accessibility",
        description: "Corner gestures not working.",
        href: "#accessibility",
      },
      {
        title: "iOS install",
        description: "Cannot install the iPhone app.",
        href: "#ios-install",
      },
    ],
  },
];

export default function DocsPage() {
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
              Documentation
            </h1>
            <p className="text-body text-lg">
              Everything you need to use Notchi on your Mac.
            </p>
          </motion.div>
        </div>
      </section>

      {/* Quick links */}
      <section className="py-16 bg-[var(--color-bg-primary)]">
        <div className="max-w-6xl mx-auto px-6">
          <div className="grid md:grid-cols-3 gap-6">
            {sections.map((section, sectionIndex) => (
              <motion.div
                key={section.title}
                initial={{ opacity: 0, y: 20 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true }}
                transition={{ delay: sectionIndex * 0.1 }}
              >
                <h2 className="text-[var(--color-text-primary)] font-semibold mb-4">
                  {section.title}
                </h2>
                <div className="space-y-3">
                  {section.items.map((item) => (
                    <a
                      key={item.title}
                      href={item.href}
                      className="block card p-4 hover:border-[var(--color-accent)] transition-colors"
                    >
                      <h3 className="text-[var(--color-text-primary)] font-medium mb-1">
                        {item.title}
                      </h3>
                      <p className="text-[var(--color-text-secondary)] text-sm">
                        {item.description}
                      </p>
                    </a>
                  ))}
                </div>
              </motion.div>
            ))}
          </div>
        </div>
      </section>

      {/* Install macOS */}
      <section id="install-macos" className="py-16 bg-[var(--color-bg-secondary)] scroll-mt-20">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-6">
              Install on macOS
            </h2>
            <div className="card p-6">
              <ol className="space-y-4">
                <li className="flex items-start gap-4">
                  <span className="feature-number flex-shrink-0">1</span>
                  <div>
                    <p className="text-[var(--color-text-primary)] font-medium">Download the ZIP</p>
                    <p className="text-[var(--color-text-secondary)] text-sm mt-1">
                      Download <code>Notchi-macOS.zip</code> from the{" "}
                      <a href="https://github.com/DebuggedPro/notchi/releases/latest" className="link" target="_blank" rel="noopener noreferrer">
                        releases page
                      </a>.
                    </p>
                  </div>
                </li>
                <li className="flex items-start gap-4">
                  <span className="feature-number flex-shrink-0">2</span>
                  <div>
                    <p className="text-[var(--color-text-primary)] font-medium">Unzip and move to Applications</p>
                    <p className="text-[var(--color-text-secondary)] text-sm mt-1">
                      Double-click the ZIP to unzip <code>Notchi.app</code>, then move it to your Applications folder.
                    </p>
                  </div>
                </li>
                <li className="flex items-start gap-4">
                  <span className="feature-number flex-shrink-0">3</span>
                  <div>
                    <p className="text-[var(--color-text-primary)] font-medium">Bypass Gatekeeper</p>
                    <p className="text-[var(--color-text-secondary)] text-sm mt-1">
                      Right-click <code>Notchi.app</code>, choose <strong>Open</strong>, then confirm <strong>Open</strong> in the dialog. The app is ad-hoc signed and not notarized.
                    </p>
                  </div>
                </li>
              </ol>
            </div>
          </motion.div>
        </div>
      </section>

      {/* First Launch */}
      <section id="first-launch" className="py-16 bg-[var(--color-bg-primary)] scroll-mt-20">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-6">
              First launch
            </h2>
            <div className="grid md:grid-cols-2 gap-8 items-start">
              <div className="card p-6">
                <p className="text-[var(--color-text-secondary)] mb-4">
                  On first launch, Notchi shows a friendly welcome screen that guides you through setup:
                </p>
                <ul className="space-y-2 text-[var(--color-text-secondary)]">
                  <li className="flex items-start gap-2">
                    <span className="text-green-500">✓</span>
                    <span>Choose your preferred appearance (Liquid Glass, Light, Dark)</span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-green-500">✓</span>
                    <span>Configure notch behavior and triggers</span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-green-500">✓</span>
                    <span>Grant permissions if needed</span>
                  </li>
                  <li className="flex items-start gap-2">
                    <span className="text-green-500">✓</span>
                    <span>Pair your iPhone for Notchi Portal</span>
                  </li>
                </ul>
              </div>
              <motion.div
                className="card-elevated overflow-hidden max-w-xs mx-auto"
                initial={{ opacity: 0, x: 20 }}
                whileInView={{ opacity: 1, x: 0 }}
                viewport={{ once: true }}
              >
                <Image
                  src="/screenshots/notchi-welcome.png"
                  alt="Notchi welcome screen"
                  width={320}
                  height={400}
                  className="w-full h-auto"
                />
              </motion.div>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Permissions */}
      <section id="permissions" className="py-16 bg-[var(--color-bg-secondary)] scroll-mt-20">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-6">
              Grant permissions
            </h2>
            <div className="grid md:grid-cols-2 gap-8 items-start">
              <div className="card p-6">
                <h3 className="text-[var(--color-text-primary)] font-medium mb-3">Accessibility</h3>
                <p className="text-[var(--color-text-secondary)] mb-4">
                  Accessibility permission is needed for corner gestures that close tabs or windows, minimize windows, or dismiss dialogs. Quitting or hiding an app does not need this permission.
                </p>
                <ol className="space-y-2 text-[var(--color-text-secondary)]">
                  <li>1. Open <strong>Settings → Gestures → Open Accessibility Settings</strong> in Notchi</li>
                  <li>2. Turn on <strong>Notchi</strong> under Privacy & Security → Accessibility</li>
                </ol>
              </div>
              <motion.div
                className="card-elevated overflow-hidden"
                initial={{ opacity: 0, x: 20 }}
                whileInView={{ opacity: 1, x: 0 }}
                viewport={{ once: true }}
              >
                <Image
                  src="/screenshots/notchi-settings-gestures.png"
                  alt="Notchi Gestures settings"
                  width={600}
                  height={400}
                  className="w-full h-auto"
                />
                <div className="p-4">
                  <p className="text-sm text-[var(--color-text-secondary)]">
                    Configure gestures and permissions in Settings
                  </p>
                </div>
              </motion.div>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Install iOS */}
      <section id="install-ios" className="py-16 bg-[var(--color-bg-primary)] scroll-mt-20">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-6">
              Install on iPhone
            </h2>
            <div className="card p-6">
              <div className="bg-amber-500/10 border border-amber-500/20 rounded-lg p-4 mb-6">
                <p className="text-amber-700 dark:text-amber-200 text-sm">
                  <strong>Note:</strong> The IPA is development-signed with the Debugged Pro team and only installs on registered devices. For other iPhones, build from source with your own Apple ID.
                </p>
              </div>

              <h3 className="text-[var(--color-text-primary)] font-medium mb-3">Using Xcode</h3>
              <ol className="space-y-2 text-[var(--color-text-secondary)] mb-6">
                <li>1. Connect your iPhone to your Mac</li>
                <li>2. Open <strong>Window → Devices and Simulators</strong> in Xcode</li>
                <li>3. Select your iPhone and drag <code>Notchi-Portal-iOS.ipa</code> onto the Installed Apps list</li>
              </ol>

              <h3 className="text-[var(--color-text-primary)] font-medium mb-3">Using Apple Configurator</h3>
              <ol className="space-y-2 text-[var(--color-text-secondary)] mb-6">
                <li>1. Connect your iPhone and open Apple Configurator</li>
                <li>2. Drag <code>Notchi-Portal-iOS.ipa</code> onto your device</li>
              </ol>

              <h3 className="text-[var(--color-text-primary)] font-medium mb-3">Trust the developer</h3>
              <p className="text-[var(--color-text-secondary)]">
                If iOS asks you to trust the developer, go to <strong>Settings → General → VPN & Device Management</strong> and trust the Debugged Pro team.
              </p>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Pairing */}
      <section id="pairing" className="py-16 bg-[var(--color-bg-secondary)] scroll-mt-20">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-6">
              Pair devices
            </h2>
            <div className="card p-6">
              <ol className="space-y-4">
                <li className="flex items-start gap-4">
                  <span className="feature-number flex-shrink-0">1</span>
                  <div>
                    <p className="text-[var(--color-text-primary)] font-medium">Same network</p>
                    <p className="text-[var(--color-text-secondary)] text-sm mt-1">
                      Make sure both your iPhone and Mac are on the same Wi-Fi network.
                    </p>
                  </div>
                </li>
                <li className="flex items-start gap-4">
                  <span className="feature-number flex-shrink-0">2</span>
                  <div>
                    <p className="text-[var(--color-text-primary)] font-medium">Show QR on Mac</p>
                    <p className="text-[var(--color-text-secondary)] text-sm mt-1">
                      Open <strong>Notchi → Settings → Portal</strong> on your Mac to see the pairing QR code.
                    </p>
                  </div>
                </li>
                <li className="flex items-start gap-4">
                  <span className="feature-number flex-shrink-0">3</span>
                  <div>
                    <p className="text-[var(--color-text-primary)] font-medium">Scan on iPhone</p>
                    <p className="text-[var(--color-text-secondary)] text-sm mt-1">
                      Open <strong>Notchi Portal</strong> on your iPhone and scan the QR code.
                    </p>
                  </div>
                </li>
                <li className="flex items-start gap-4">
                  <span className="feature-number flex-shrink-0">4</span>
                  <div>
                    <p className="text-[var(--color-text-primary)] font-medium">Approve on Mac</p>
                    <p className="text-[var(--color-text-secondary)] text-sm mt-1">
                      The Mac asks before a new phone can connect. Approve the connection.
                    </p>
                  </div>
                </li>
              </ol>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Transfer files */}
      <section id="transfer" className="py-16 bg-[var(--color-bg-primary)] scroll-mt-20">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-6">
              Transfer files
            </h2>
            <div className="card p-6">
              <p className="text-[var(--color-text-secondary)] mb-6">
                Once paired, you can send files directly from your iPhone to your Mac. All transfers happen locally over Wi-Fi or peer-to-peer — nothing is uploaded to any cloud.
              </p>
              <div className="grid md:grid-cols-2 gap-6">
                <div>
                  <h3 className="text-[var(--color-text-primary)] font-medium mb-3">Send from iPhone</h3>
                  <ol className="space-y-2 text-[var(--color-text-secondary)]">
                    <li>1. Open Notchi Portal on your iPhone</li>
                    <li>2. Tap the + button to select photos, videos, or files</li>
                    <li>3. Tap Send to transfer to your Mac</li>
                  </ol>
                </div>
                <div>
                  <h3 className="text-[var(--color-text-primary)] font-medium mb-3">Receive on Mac</h3>
                  <ol className="space-y-2 text-[var(--color-text-secondary)]">
                    <li>1. Files appear in the notch activity indicator</li>
                    <li>2. Click to open in Finder</li>
                    <li>3. Duplicates are automatically skipped (SHA-256)</li>
                  </ol>
                </div>
              </div>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Troubleshooting: Gatekeeper */}
      <section id="gatekeeper" className="py-16 bg-[var(--color-bg-secondary)] scroll-mt-20">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-6">
              Troubleshooting: Gatekeeper
            </h2>
            <div className="card p-6">
              <h3 className="text-[var(--color-text-primary)] font-medium mb-3">
                &quot;macOS cannot verify that this app is free from malware&quot;
              </h3>
              <p className="text-[var(--color-text-secondary)] mb-4">
                This happens because Notchi is ad-hoc signed and not notarized with Apple. To open it:
              </p>
              <ol className="space-y-2 text-[var(--color-text-secondary)]">
                <li>1. <strong>Right-click</strong> (or Control-click) on <code>Notchi.app</code></li>
                <li>2. Choose <strong>Open</strong> from the menu</li>
                <li>3. Click <strong>Open</strong> in the dialog that appears</li>
              </ol>
              <p className="text-[var(--color-text-secondary)] mt-4">
                You only need to do this once. After that, macOS remembers your choice.
              </p>
            </div>
          </motion.div>
        </div>
      </section>

      {/* Troubleshooting: Accessibility */}
      <section id="accessibility" className="py-16 bg-[var(--color-bg-primary)] scroll-mt-20">
        <div className="max-w-4xl mx-auto px-6">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <h2 className="text-display text-2xl text-[var(--color-text-primary)] mb-6">
              Troubleshooting: Corner gestures not working
            </h2>
            <div className="card p-6">
              <p className="text-[var(--color-text-secondary)] mb-4">
                If corner gestures don&apos;t trigger actions:
              </p>
              <ol className="space-y-2 text-[var(--color-text-secondary)]">
                <li>1. Check that Accessibility permission is granted in System Settings</li>
                <li>2. Try removing and re-adding Notchi in Accessibility settings</li>
                <li>3. Restart Notchi after granting permission</li>
                <li>4. Make sure the gesture trigger method is enabled (swipe, scroll, middle-click)</li>
              </ol>
            </div>
          </motion.div>
        </div>
      </section>

      {/* CTA */}
      <section className="py-16 bg-[var(--color-bg-secondary)]">
        <div className="max-w-3xl mx-auto px-6 text-center">
          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
          >
            <p className="text-[var(--color-text-secondary)] mb-4">
              Have more questions?
            </p>
            <a
              href="https://github.com/DebuggedPro/notchi/issues"
              target="_blank"
              rel="noopener noreferrer"
              className="btn-secondary inline-flex"
            >
              Open an issue on GitHub
            </a>
          </motion.div>
        </div>
      </section>
    </div>
  );
}
