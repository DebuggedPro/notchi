"use client";

import { motion } from "framer-motion";
import { playHoverTick, playClickPop } from "@/lib/sound";
import { triggerMascotEvent } from "@/lib/mascotContext";

const DOWNLOADS = [
  {
    id: "macos",
    title: "Notchi for macOS",
    version: "v0.1.1",
    size: "2.2 MB",
    icon: "/icons/apple.svg",
    href: "https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-macOS.zip",
    primary: true,
  },
  {
    id: "ios",
    title: "Notchi Portal for iPhone",
    version: "v0.1.1",
    size: "535 KB",
    icon: "/icons/smartphone.svg",
    href: "https://github.com/DebuggedPro/notchi/releases/download/v0.1.1/Notchi-Portal-iOS.ipa",
    primary: false,
  },
];

export function Download() {
  return (
    <section id="download" className="py-24 sm:py-32 px-4 sm:px-6">
      <div className="max-w-4xl mx-auto">
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.6 }}
          className="text-center mb-12"
        >
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-green-100/80 text-green-600 text-sm font-medium mb-4">
            <img src="/icons/download.svg" alt="" className="w-4 h-4" />
            Download
          </div>
          <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-ink mb-4">
            Get Notchi Now
          </h2>
          <p className="text-lg text-ink-light max-w-2xl mx-auto">
            Download Notchi for your Mac and the companion Portal app for your
            iPhone. Both are 100% free and open source.
          </p>
        </motion.div>

        <div className="grid sm:grid-cols-2 gap-6">
          {DOWNLOADS.map((item, index) => (
            <motion.a
              key={item.id}
              href={item.href}
              initial={{ opacity: 0, y: 20 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true }}
              transition={{ delay: index * 0.1, duration: 0.5 }}
              className={`relative p-6 sm:p-8 rounded-3xl glass overflow-hidden group ${
                item.primary
                  ? "ring-2 ring-sky-500/30 bg-gradient-to-br from-white/90 to-sky-50/90"
                  : ""
              }`}
              onMouseEnter={playHoverTick}
              onClick={() => {
                playClickPop();
                triggerMascotEvent("jump");
              }}
              whileHover={{ scale: 1.02, y: -4 }}
              whileTap={{ scale: 0.98 }}
            >
              <div className="flex items-start gap-4">
                <div
                  className={`w-14 h-14 rounded-2xl flex items-center justify-center ${
                    item.primary
                      ? "bg-gradient-to-br from-sky-500 to-sky-600"
                      : "bg-gradient-to-br from-gray-700 to-gray-800"
                  }`}
                >
                  <img
                    src={item.icon}
                    alt=""
                    className="w-7 h-7 invert"
                  />
                </div>

                <div className="flex-1">
                  <h3 className="text-xl font-semibold text-ink mb-1">
                    {item.title}
                  </h3>
                  <p className="text-ink-light text-sm">
                    {item.version} • {item.size}
                  </p>
                </div>

                <motion.div
                  className="w-10 h-10 rounded-full bg-ink/5 flex items-center justify-center group-hover:bg-sky-500 transition-colors"
                  whileHover={{ scale: 1.1 }}
                >
                  <img
                    src="/icons/arrow-down.svg"
                    alt=""
                    className="w-5 h-5 group-hover:invert transition-all"
                  />
                </motion.div>
              </div>

              {item.primary && (
                <div className="mt-4 pt-4 border-t border-sky-100">
                  <p className="text-sm text-ink-light">
                    Requires macOS 14 or later. Works on Apple Silicon and Intel Macs.
                  </p>
                </div>
              )}
            </motion.a>
          ))}
        </div>

        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ delay: 0.3, duration: 0.5 }}
          className="mt-8 text-center"
        >
          <a
            href="https://github.com/DebuggedPro/notchi/releases/latest"
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-2 text-sm text-ink-light hover:text-ink transition-colors"
            onMouseEnter={playHoverTick}
            onClick={playClickPop}
          >
            <img src="/icons/github.svg" alt="" className="w-4 h-4" />
            View all releases on GitHub
            <img src="/icons/external-link.svg" alt="" className="w-4 h-4 opacity-50" />
          </a>
        </motion.div>
      </div>
    </section>
  );
}
