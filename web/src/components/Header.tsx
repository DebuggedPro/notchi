"use client";

import { useState, useEffect, useCallback } from "react";
import { motion, AnimatePresence } from "framer-motion";
import Link from "next/link";
import { usePathname } from "next/navigation";
import Image from "next/image";
import { isSoundEnabled, toggleSound, playClickPop, initAudio } from "@/lib/sound";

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

function AppleIcon({ className = "" }: { className?: string }) {
  return (
    <svg className={className} width="14" height="17" viewBox="0 0 14 17" fill="currentColor">
      <path d="M13.5 12.566c-.324.75-.714 1.44-1.172 2.072-.625.864-1.136 1.462-1.53 1.794-.612.546-1.268.826-1.97.842-.504 0-1.112-.143-1.82-.432-.71-.288-1.362-.431-1.958-.431-.625 0-1.295.143-2.012.431-.718.29-1.296.44-1.737.455-.673.028-1.344-.26-2.013-.866-.427-.363-.96-.986-1.6-1.869-.686-.943-1.25-2.036-1.692-3.282C.666 9.887.5 8.57.5 7.293c0-1.47.318-2.738.953-3.8.5-.853 1.165-1.526 1.998-2.02.833-.494 1.733-.746 2.702-.762.535 0 1.236.166 2.108.49.869.327 1.427.493 1.67.493.182 0 .8-.194 1.848-.58.99-.358 1.826-.507 2.513-.448 1.857.15 3.252.882 4.18 2.2-1.66 1.007-2.482 2.416-2.466 4.223.015 1.407.525 2.579 1.527 3.51.455.432.962.766 1.527 1.002-.122.356-.252.697-.39 1.024zM10.372.166c0 1.103-.403 2.133-1.206 3.085-.969 1.132-2.14 1.786-3.412 1.683a3.432 3.432 0 01-.026-.418c0-1.059.461-2.192 1.28-3.118.408-.47.928-.86 1.56-1.17.63-.307 1.226-.476 1.788-.507.016.148.016.297.016.445z" />
    </svg>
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
            <Link href="/#download" className="btn-black-pill">
              <AppleIcon className="w-3.5 h-4 shrink-0" />
              <span>Download Notchi</span>
              <span className="ml-0.5">→</span>
            </Link>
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
              <Link
                href="/#download"
                className="btn-blue mt-3 text-center"
                onClick={() => setIsMobileMenuOpen(false)}
              >
                <AppleIcon className="w-3.5 h-4 shrink-0" />
                Download Notchi
              </Link>
            </nav>
          </motion.div>
        )}
      </AnimatePresence>
    </header>
  );
}
