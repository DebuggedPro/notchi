"use client";

import { useState, useEffect, useCallback } from "react";
import { motion, AnimatePresence } from "framer-motion";
import Link from "next/link";
import { usePathname } from "next/navigation";
import Image from "next/image";
import { isSoundEnabled, toggleSound, playClickPop, initAudio } from "@/lib/sound";
import { AppleIcon } from "@/components/AppleIcon";
import { useDownloadModal, MACOS_DOWNLOAD_URL } from "@/lib/downloadModalContext";

const navItems = [
  { name: "Features", href: "/features" },
  { name: "How it works", href: "/how-it-works" },
  { name: "Changelog", href: "/changelog" },
  { name: "Docs", href: "/docs" },
  { name: "About", href: "/about" },
];

function ActivityBars({ active, onClick }: { active: boolean; onClick: () => void }) {
  return (
    <button
      onClick={onClick}
      className="relative w-10 h-10 rounded-full flex items-center justify-center hover:bg-black/5 transition-colors"
      aria-label={active ? "Mute sounds" : "Unmute sounds"}
      title={active ? "Sound on (click to mute)" : "Sound off (click to unmute)"}
    >
      <div className="activity-bars mr-0">
        {[0, 1, 2, 3].map((i) => (
          <motion.div
            key={i}
            className="activity-bar"
            style={{
              backgroundColor: active ? "#1D1D1F" : "#CCCCCC",
            }}
            animate={
              active
                ? {
                    scaleY: [1, 1.5, 0.8, 1.2, 1],
                    transition: {
                      duration: 0.6,
                      repeat: Infinity,
                      delay: i * 0.1,
                      ease: "easeInOut",
                    },
                  }
                : { scaleY: 0.3 }
            }
          />
        ))}
      </div>
      {!active && (
        <div className="absolute inset-0 flex items-center justify-center pointer-events-none">
          <div className="w-6 h-0.5 bg-red-400 rotate-45 rounded-full" />
        </div>
      )}
    </button>
  );
}

export default function Header() {
  const [isScrolled, setIsScrolled] = useState(false);
  const [isMobileMenuOpen, setIsMobileMenuOpen] = useState(false);
  const [soundActive, setSoundActive] = useState(() => {
    if (typeof window === "undefined") return true;
    initAudio();
    return isSoundEnabled();
  });
  const pathname = usePathname();
  const { triggerDownload } = useDownloadModal();

  useEffect(() => {
    const handleScroll = () => {
      setIsScrolled(window.scrollY > 40);
    };
    window.addEventListener("scroll", handleScroll, { passive: true });
    handleScroll();
    return () => window.removeEventListener("scroll", handleScroll);
  }, []);

  const handleSoundToggle = useCallback(() => {
    playClickPop();
    const newState = toggleSound();
    setSoundActive(newState);
  }, []);

  const handleMacDownload = useCallback(() => {
    playClickPop();
    triggerDownload(MACOS_DOWNLOAD_URL);
    setIsMobileMenuOpen(false);
  }, [triggerDownload]);

  return (
    <header className="pointer-events-none fixed inset-x-0 top-0 z-50">
      <motion.div
        className="pointer-events-auto mx-auto grid items-center transition-all duration-700 ease-[cubic-bezier(0.32,0.72,0,1)]"
        style={{
          width: isScrolled ? "fit-content" : "min(100%, 1440px)",
          paddingLeft: isScrolled ? "12px" : "clamp(24px, 5vw, 72px)",
          paddingRight: isScrolled ? "12px" : "clamp(24px, 5vw, 72px)",
          marginTop: isScrolled ? "16px" : "0",
          height: isScrolled ? "56px" : "72px",
          borderRadius: isScrolled ? "9999px" : "0",
          background: isScrolled ? "rgba(255, 255, 255, 0.92)" : "transparent",
          backdropFilter: isScrolled ? "blur(20px) saturate(180%)" : "none",
          boxShadow: isScrolled ? "0 8px 30px rgba(0,0,0,0.08)" : "none",
          border: isScrolled ? "1px solid rgba(0,0,0,0.05)" : "none",
        }}
        layout
      >
        <div className="flex items-center justify-between gap-6 w-full">
          {/* Logo */}
          <Link href="/" className="flex items-center gap-2 shrink-0">
            {isScrolled ? (
              <Image
                src="/brand/notchi-symbol-primary.svg"
                alt="Notchi"
                width={28}
                height={28}
                className="h-7 w-7"
              />
            ) : (
              <Image
                src="/brand/notchi-horizontal-primary.svg"
                alt="Notchi"
                width={110}
                height={24}
                className="h-6 w-auto"
              />
            )}
          </Link>

          {/* Desktop Navigation */}
          <nav className="hidden md:flex items-center gap-1">
            {navItems.map((item) => (
              <Link
                key={item.name}
                href={item.href}
                className={`nav-link ${
                  pathname === item.href ? "bg-black/5" : ""
                }`}
              >
                {item.name}
              </Link>
            ))}
          </nav>

          {/* Right side - Activity bars + Download button */}
          <div className="hidden md:flex items-center gap-2 shrink-0">
            <ActivityBars active={soundActive} onClick={handleSoundToggle} />
            <button
              type="button"
              onClick={handleMacDownload}
              className="btn-black-pill"
            >
              <AppleIcon className="w-4 h-4 shrink-0" />
              <span>Download Notchi</span>
              <span className="ml-0.5">→</span>
            </button>
          </div>

          {/* Mobile menu button */}
          <button
            className="md:hidden w-10 h-10 rounded-full flex items-center justify-center hover:bg-black/5 transition-colors"
            onClick={() => setIsMobileMenuOpen(!isMobileMenuOpen)}
            aria-label="Toggle menu"
          >
            <svg
              className="w-5 h-5"
              fill="none"
              stroke="currentColor"
              viewBox="0 0 24 24"
            >
              {isMobileMenuOpen ? (
                <path
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  strokeWidth={1.5}
                  d="M6 18L18 6M6 6l12 12"
                />
              ) : (
                <path
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  strokeWidth={1.5}
                  d="M4 6h16M4 12h16M4 18h16"
                />
              )}
            </svg>
          </button>
        </div>
      </motion.div>

      {/* Mobile menu */}
      <AnimatePresence>
        {isMobileMenuOpen && (
          <motion.div
            className="pointer-events-auto md:hidden mx-4 mt-2 rounded-2xl bg-white/95 backdrop-blur-xl border border-black/5 shadow-lg overflow-hidden"
            initial={{ opacity: 0, y: -10, scale: 0.95 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: -10, scale: 0.95 }}
            transition={{ duration: 0.2 }}
          >
            <nav className="flex flex-col p-4 gap-1">
              {navItems.map((item) => (
                <Link
                  key={item.name}
                  href={item.href}
                  className={`px-4 py-3 text-sm font-medium rounded-xl transition-colors ${
                    pathname === item.href
                      ? "bg-black/5 text-[#1D1D1F]"
                      : "text-[#6E6E73] hover:bg-black/5 hover:text-[#1D1D1F]"
                  }`}
                  onClick={() => setIsMobileMenuOpen(false)}
                >
                  {item.name}
                </Link>
              ))}
              <div className="flex items-center justify-between px-4 py-3 border-t border-black/5 mt-2 pt-4">
                <span className="text-sm text-[#6E6E73]">Sound effects</span>
                <ActivityBars active={soundActive} onClick={handleSoundToggle} />
              </div>
              <button
                type="button"
                className="btn-blue mt-3 text-center w-full"
                onClick={handleMacDownload}
              >
                <AppleIcon className="w-4 h-4 shrink-0" />
                Download Notchi
              </button>
            </nav>
          </motion.div>
        )}
      </AnimatePresence>
    </header>
  );
}
