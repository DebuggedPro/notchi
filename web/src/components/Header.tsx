"use client";

import { useState, useEffect } from "react";
import { motion } from "framer-motion";
import { useScrollProgress } from "@/hooks/useScrollProgress";
import {
  isSoundEnabled,
  toggleSound,
  playHoverTick,
  playClickPop,
  initAudio,
} from "@/lib/sound";

export function Header() {
  const [scrolled, setScrolled] = useState(false);
  const [soundOn, setSoundOn] = useState(true);
  const [mounted, setMounted] = useState(false);
  const progress = useScrollProgress();

  useEffect(() => {
    setMounted(true);
    setSoundOn(isSoundEnabled());

    const handleScroll = () => {
      setScrolled(window.scrollY > 24);
    };

    handleScroll();
    window.addEventListener("scroll", handleScroll, { passive: true });
    return () => window.removeEventListener("scroll", handleScroll);
  }, []);

  const handleSoundToggle = () => {
    initAudio();
    const newState = toggleSound();
    setSoundOn(newState);
    if (newState) {
      playClickPop();
    }
  };

  const handleNavHover = () => {
    playHoverTick();
  };

  const handleNavClick = () => {
    playClickPop();
  };

  return (
    <>
      <div
        className="scroll-progress"
        style={{ transform: `scaleX(${progress})` }}
      />
      <header
        className={`fixed top-0 left-0 right-0 z-50 transition-all duration-500 ${
          scrolled
            ? "py-3 bg-white/80 backdrop-blur-xl border-b border-white/50 shadow-sm"
            : "py-5"
        }`}
      >
        <div className="max-w-6xl mx-auto px-4 sm:px-6 flex items-center justify-between">
          <a
            href="/"
            className="flex items-center gap-2 text-ink font-semibold text-lg"
            onMouseEnter={handleNavHover}
            onClick={handleNavClick}
          >
            <img
              src="/icons/notchi-logo.svg"
              alt="Notchi"
              className="w-8 h-8"
              onError={(e) => {
                e.currentTarget.style.display = "none";
              }}
            />
            <span className="hidden sm:inline">Notchi</span>
          </a>

          <nav className="hidden md:flex items-center gap-8">
            {["Features", "Download", "Waitlist", "GitHub"].map((item) => (
              <a
                key={item}
                href={
                  item === "GitHub"
                    ? "https://github.com/DebuggedPro/notchi"
                    : `#${item.toLowerCase()}`
                }
                target={item === "GitHub" ? "_blank" : undefined}
                rel={item === "GitHub" ? "noopener noreferrer" : undefined}
                className="text-ink-light hover:text-ink transition-colors text-sm font-medium"
                onMouseEnter={handleNavHover}
                onClick={handleNavClick}
              >
                {item}
              </a>
            ))}
          </nav>

          <div className="flex items-center gap-3">
            <button
              onClick={handleSoundToggle}
              className="relative flex items-center justify-center w-10 h-10 rounded-full hover:bg-black/5 transition-colors group"
              title={soundOn ? "Sound effects on" : "Sound effects off"}
              aria-label={soundOn ? "Sound effects on" : "Sound effects off"}
            >
              <div className="flex items-center justify-center gap-[3px] h-5">
                {[0, 1, 2, 3].map((i) => (
                  <motion.span
                    key={i}
                    className="w-[3px] rounded-full bg-ink-light"
                    animate={{
                      height: mounted && soundOn ? [8, 16, 8] : 8,
                      opacity: soundOn ? 1 : 0.4,
                    }}
                    transition={{
                      duration: 0.6,
                      repeat: soundOn ? Infinity : 0,
                      delay: i * 0.1,
                      ease: "easeInOut",
                    }}
                  />
                ))}
              </div>
              <span className="absolute -bottom-8 left-1/2 -translate-x-1/2 text-xs text-ink-muted opacity-0 group-hover:opacity-100 transition-opacity whitespace-nowrap pointer-events-none">
                {soundOn ? "Sound on" : "Sound off"}
              </span>
            </button>

            <motion.a
              href="#download"
              className="hidden sm:flex items-center gap-2 px-4 py-2 bg-ink text-white rounded-full text-sm font-medium hover:bg-ink-light transition-colors"
              whileHover={{ scale: 1.02 }}
              whileTap={{ scale: 0.96 }}
              onMouseEnter={handleNavHover}
              onClick={handleNavClick}
            >
              <img
                src="/icons/download.svg"
                alt=""
                className="w-4 h-4 invert"
              />
              Download Notchi
            </motion.a>
          </div>
        </div>
      </header>
    </>
  );
}
