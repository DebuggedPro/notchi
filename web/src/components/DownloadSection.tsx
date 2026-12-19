"use client";

import { motion } from "framer-motion";

const downloads = [
  {
    platform: "macOS",
    name: "Notchi",
    bundleId: "com.debuggedpro.notchi",
    icon: "💻",
    size: "2.2 MB",
    version: "v0.1.1",
    url: "https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-macOS.zip",
    gradient: "from-blue-500 to-indigo-600",
    requirements: "macOS 14 or later",
  },
  {
    platform: "iPhone",
    name: "Notchi Portal",
    bundleId: "com.debuggedpro.notchi.portal",
    icon: "📱",
    size: "535 KB",
    version: "v0.1.1",
    url: "https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-Portal-iOS.ipa",
    gradient: "from-purple-500 to-pink-600",
    requirements: "iOS 26 or later",
  },
];

const springConfig = {
  type: "spring" as const,
  stiffness: 400,
  damping: 30,
};

export default function DownloadSection() {
  return (
    <div className="w-full">
      <div className="grid md:grid-cols-2 gap-6">
        {downloads.map((download, index) => (
          <motion.a
            key={download.platform}
            href={download.url}
            className="group relative block"
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true }}
            transition={{ ...springConfig, delay: index * 0.1 }}
          >
            {/* Glow effect */}
            <div
              className={`absolute inset-0 bg-gradient-to-r ${download.gradient} rounded-2xl blur-xl opacity-0 group-hover:opacity-30 transition-opacity duration-500`}
            />

            <div className="relative p-6 rounded-2xl bg-white/5 border border-white/10 backdrop-blur-sm hover:bg-white/10 hover:border-white/20 transition-all duration-300">
              <div className="flex items-start gap-4">
                {/* Icon */}
                <div
                  className={`flex-shrink-0 w-16 h-16 rounded-2xl bg-gradient-to-br ${download.gradient} flex items-center justify-center text-3xl shadow-lg`}
                >
                  {download.icon}
                </div>

                {/* Info */}
                <div className="flex-1 min-w-0">
                  <div className="flex items-center gap-2 mb-1">
                    <h3 className="text-xl font-semibold text-white">
                      {download.name}
                    </h3>
                    <span className="px-2 py-0.5 rounded-full bg-white/10 text-white/60 text-xs">
                      {download.version}
                    </span>
                  </div>
                  <p className="text-white/40 text-xs mb-2">{download.bundleId}</p>
                  <p className="text-white/60 text-sm">{download.platform}</p>
                  <div className="flex items-center gap-4 mt-3">
                    <span className="text-white/40 text-xs">{download.size}</span>
                    <span className="text-white/40 text-xs">
                      {download.requirements}
                    </span>
                  </div>
                </div>

                {/* Download arrow */}
                <div className="flex-shrink-0">
                  <div className="w-10 h-10 rounded-full bg-white/10 flex items-center justify-center group-hover:bg-white/20 transition-colors">
                    <svg
                      className="w-5 h-5 text-white transform group-hover:translate-y-0.5 transition-transform"
                      fill="none"
                      stroke="currentColor"
                      viewBox="0 0 24 24"
                    >
                      <path
                        strokeLinecap="round"
                        strokeLinejoin="round"
                        strokeWidth={2}
                        d="M19 14l-7 7m0 0l-7-7m7 7V3"
                      />
                    </svg>
                  </div>
                </div>
              </div>
            </div>
          </motion.a>
        ))}
      </div>

      {/* Install instructions */}
      <motion.div
        className="mt-8 p-6 rounded-2xl bg-white/5 border border-white/10"
        initial={{ opacity: 0, y: 20 }}
        whileInView={{ opacity: 1, y: 0 }}
        viewport={{ once: true }}
        transition={{ ...springConfig, delay: 0.2 }}
      >
        <h4 className="text-white font-semibold mb-4 flex items-center gap-2">
          <span className="text-lg">📋</span>
          Installation Notes
        </h4>

        <div className="grid md:grid-cols-2 gap-6">
          {/* macOS */}
          <div>
            <h5 className="text-white/80 text-sm font-medium mb-2 flex items-center gap-2">
              <span>💻</span> macOS
            </h5>
            <ul className="space-y-2 text-white/60 text-sm">
              <li className="flex items-start gap-2">
                <span className="text-white/40 mt-1">1.</span>
                <span>Unzip and move <code className="px-1 py-0.5 rounded bg-white/10 text-xs">Notchi.app</code> to Applications</span>
              </li>
              <li className="flex items-start gap-2">
                <span className="text-white/40 mt-1">2.</span>
                <span>Right-click → Open to bypass Gatekeeper (ad-hoc signed)</span>
              </li>
              <li className="flex items-start gap-2">
                <span className="text-white/40 mt-1">3.</span>
                <span>Grant Accessibility permission for corner gestures</span>
              </li>
            </ul>
          </div>

          {/* iOS */}
          <div>
            <h5 className="text-white/80 text-sm font-medium mb-2 flex items-center gap-2">
              <span>📱</span> iPhone
            </h5>
            <ul className="space-y-2 text-white/60 text-sm">
              <li className="flex items-start gap-2">
                <span className="text-white/40 mt-1">1.</span>
                <span>Install via Xcode (Devices & Simulators) or Apple Configurator</span>
              </li>
              <li className="flex items-start gap-2">
                <span className="text-white/40 mt-1">2.</span>
                <span>Trust the developer in Settings → General → Device Management</span>
              </li>
              <li className="flex items-start gap-2">
                <span className="text-white/40 mt-1">3.</span>
                <span>Scan QR from Notchi → Settings → Portal on Mac to pair</span>
              </li>
            </ul>
          </div>
        </div>

        {/* Note about provisioning */}
        <div className="mt-4 p-3 rounded-lg bg-amber-500/10 border border-amber-500/20">
          <p className="text-amber-200/80 text-xs">
            <span className="font-medium">Note:</span> The iOS IPA is development-signed with the Debugged Pro team and only installs on registered devices. For other iPhones, build from source with your own Apple ID.
          </p>
        </div>
      </motion.div>

      {/* Releases link */}
      <div className="text-center mt-6">
        <a
          href="https://github.com/DebuggedPro/notchi/releases/latest"
          target="_blank"
          rel="noopener noreferrer"
          className="inline-flex items-center gap-2 text-white/60 hover:text-white text-sm transition-colors"
        >
          <svg className="w-5 h-5" fill="currentColor" viewBox="0 0 24 24">
            <path d="M12 0c-6.626 0-12 5.373-12 12 0 5.302 3.438 9.8 8.207 11.387.599.111.793-.261.793-.577v-2.234c-3.338.726-4.033-1.416-4.033-1.416-.546-1.387-1.333-1.756-1.333-1.756-1.089-.745.083-.729.083-.729 1.205.084 1.839 1.237 1.839 1.237 1.07 1.834 2.807 1.304 3.492.997.107-.775.418-1.305.762-1.604-2.665-.305-5.467-1.334-5.467-5.931 0-1.311.469-2.381 1.236-3.221-.124-.303-.535-1.524.117-3.176 0 0 1.008-.322 3.301 1.23.957-.266 1.983-.399 3.003-.404 1.02.005 2.047.138 3.006.404 2.291-1.552 3.297-1.23 3.297-1.23.653 1.653.242 2.874.118 3.176.77.84 1.235 1.911 1.235 3.221 0 4.609-2.807 5.624-5.479 5.921.43.372.823 1.102.823 2.222v3.293c0 .319.192.694.801.576 4.765-1.589 8.199-6.086 8.199-11.386 0-6.627-5.373-12-12-12z" />
          </svg>
          View all releases on GitHub
        </a>
      </div>
    </div>
  );
}
