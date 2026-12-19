"use client";

import { motion } from "framer-motion";
import { playHoverTick, playClickPop } from "@/lib/sound";

const LINKS = [
  { label: "GitHub", href: "https://github.com/DebuggedPro/notchi", external: true },
  { label: "Releases", href: "https://github.com/DebuggedPro/notchi/releases", external: true },
  { label: "Issues", href: "https://github.com/DebuggedPro/notchi/issues", external: true },
];

export function Footer() {
  return (
    <footer className="py-12 px-4 sm:px-6 border-t border-ink/5">
      <div className="max-w-6xl mx-auto">
        <div className="flex flex-col sm:flex-row items-center justify-between gap-6">
          <div className="flex items-center gap-3">
            <img
              src="/icons/notchi-logo.svg"
              alt="Notchi"
              className="w-8 h-8"
            />
            <div>
              <p className="font-semibold text-ink">Notchi</p>
              <p className="text-sm text-ink-muted">
                100% free & open source
              </p>
            </div>
          </div>

          <nav className="flex items-center gap-6">
            {LINKS.map((link) => (
              <motion.a
                key={link.label}
                href={link.href}
                target={link.external ? "_blank" : undefined}
                rel={link.external ? "noopener noreferrer" : undefined}
                className="text-sm text-ink-light hover:text-ink transition-colors"
                onMouseEnter={playHoverTick}
                onClick={playClickPop}
                whileHover={{ y: -1 }}
              >
                {link.label}
              </motion.a>
            ))}
          </nav>

          <div className="flex items-center gap-4">
            <motion.a
              href="https://github.com/DebuggedPro/notchi"
              target="_blank"
              rel="noopener noreferrer"
              className="w-10 h-10 rounded-full bg-ink/5 hover:bg-ink/10 flex items-center justify-center transition-colors"
              onMouseEnter={playHoverTick}
              onClick={playClickPop}
              whileHover={{ scale: 1.1 }}
              whileTap={{ scale: 0.95 }}
            >
              <img src="/icons/github.svg" alt="GitHub" className="w-5 h-5" />
            </motion.a>
          </div>
        </div>

        <div className="mt-8 pt-8 border-t border-ink/5 text-center">
          <p className="text-sm text-ink-muted">
            Made with care by{" "}
            <a
              href="https://github.com/DebuggedPro"
              target="_blank"
              rel="noopener noreferrer"
              className="text-ink-light hover:text-ink transition-colors"
              onMouseEnter={playHoverTick}
            >
              Debugged Pro
            </a>
            . Open source under the{" "}
            <a
              href="https://github.com/DebuggedPro/notchi/blob/main/LICENSE"
              target="_blank"
              rel="noopener noreferrer"
              className="text-ink-light hover:text-ink transition-colors"
              onMouseEnter={playHoverTick}
            >
              MIT License
            </a>
            .
          </p>
        </div>
      </div>
    </footer>
  );
}
