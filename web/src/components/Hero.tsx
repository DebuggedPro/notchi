"use client";

import { useState, useRef } from "react";
import { motion, useScroll, useTransform } from "framer-motion";
import { playHoverTick, playClickPop, playNotchExpand, playNotchCollapse } from "@/lib/sound";

const SPEECH_BUBBLES = [
  "Hey!",
  "Try the notch!",
  "100% Free!",
  "Open Source!",
  "Corner gestures!",
  "No tracking!",
];

export function Hero() {
  const [notchExpanded, setNotchExpanded] = useState(false);
  const [bubbleIndex, setBubbleIndex] = useState(0);
  const [showBubble, setShowBubble] = useState(false);
  const heroRef = useRef<HTMLDivElement>(null);

  const { scrollYProgress } = useScroll({
    target: heroRef,
    offset: ["start start", "end start"],
  });

  const macbookY = useTransform(scrollYProgress, [0, 1], [0, 100]);
  const macbookScale = useTransform(scrollYProgress, [0, 0.5], [1, 0.95]);
  const cloudOffset1 = useTransform(scrollYProgress, [0, 1], [0, -50]);
  const cloudOffset2 = useTransform(scrollYProgress, [0, 1], [0, -30]);

  const handleNotchClick = () => {
    const newExpanded = !notchExpanded;
    setNotchExpanded(newExpanded);
    if (newExpanded) {
      playNotchExpand();
    } else {
      playNotchCollapse();
    }
  };

  const handleMascotClick = () => {
    playClickPop();
    setShowBubble(true);
    setBubbleIndex((prev) => (prev + 1) % SPEECH_BUBBLES.length);
    setTimeout(() => setShowBubble(false), 2000);
  };

  return (
    <section ref={heroRef} className="relative min-h-screen pt-32 pb-20 overflow-hidden">
      <motion.div
        className="absolute top-[8%] left-[5%] w-48 h-24 opacity-40"
        style={{ y: cloudOffset1 }}
      >
        <svg viewBox="0 0 200 100" fill="white">
          <ellipse cx="60" cy="60" rx="50" ry="30" />
          <ellipse cx="100" cy="50" rx="45" ry="35" />
          <ellipse cx="140" cy="60" rx="40" ry="25" />
        </svg>
      </motion.div>

      <motion.div
        className="absolute top-[12%] right-[8%] w-40 h-20 opacity-30"
        style={{ y: cloudOffset2 }}
      >
        <svg viewBox="0 0 200 100" fill="white">
          <ellipse cx="50" cy="55" rx="40" ry="25" />
          <ellipse cx="90" cy="45" rx="50" ry="30" />
          <ellipse cx="140" cy="55" rx="35" ry="22" />
        </svg>
      </motion.div>

      <div className="relative max-w-6xl mx-auto px-4 sm:px-6">
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.6 }}
          className="text-center mb-12"
        >
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-sky-100/80 text-sky-600 text-sm font-medium mb-6">
            <img src="/icons/sparkle.svg" alt="" className="w-4 h-4" />
            100% Free & Open Source
          </div>

          <h1 className="text-4xl sm:text-5xl lg:text-6xl font-bold text-ink leading-tight mb-6">
            Turn Your MacBook Notch
            <br />
            <span className="text-gradient">Into a Live Dashboard</span>
          </h1>

          <p className="text-lg sm:text-xl text-ink-light max-w-2xl mx-auto mb-8">
            Notchi transforms the MacBook notch into a live dashboard with media
            controls, corner gestures, and seamless iPhone file transfer.
          </p>

          <div className="flex flex-wrap items-center justify-center gap-4">
            <motion.a
              href="#download"
              className="inline-flex items-center gap-2 px-6 py-3 bg-ink text-white rounded-full font-medium hover:bg-ink-light transition-colors"
              whileHover={{ scale: 1.02 }}
              whileTap={{ scale: 0.96 }}
              onMouseEnter={playHoverTick}
              onClick={playClickPop}
            >
              <img src="/icons/apple.svg" alt="" className="w-5 h-5 invert" />
              Download for macOS
            </motion.a>

            <motion.a
              href="#waitlist"
              className="inline-flex items-center gap-2 px-6 py-3 bg-sky-500 text-white rounded-full font-medium hover:bg-sky-600 transition-colors"
              whileHover={{ scale: 1.02 }}
              whileTap={{ scale: 0.96 }}
              onMouseEnter={playHoverTick}
              onClick={playClickPop}
            >
              <img src="/icons/bell.svg" alt="" className="w-5 h-5 invert" />
              Join Early Access
            </motion.a>
          </div>
        </motion.div>

        <motion.div
          className="relative max-w-4xl mx-auto"
          style={{ y: macbookY, scale: macbookScale }}
        >
          <div className="relative">
            <button
              onClick={handleMascotClick}
              className="absolute -top-16 -right-4 sm:right-0 z-20 cursor-pointer focus:outline-none"
            >
              <motion.div
                className="relative"
                whileHover={{ scale: 1.1 }}
                whileTap={{ scale: 0.95 }}
                animate={showBubble ? { y: [0, -8, 0] } : {}}
                transition={{ type: "spring", duration: 0.5, bounce: 0.25 }}
              >
                <img
                  src="/icons/mascot.svg"
                  alt="Notchi mascot"
                  className="w-16 h-16 sm:w-20 sm:h-20"
                />
                {showBubble && (
                  <motion.div
                    initial={{ opacity: 0, scale: 0.8, y: 10 }}
                    animate={{ opacity: 1, scale: 1, y: 0 }}
                    exit={{ opacity: 0, scale: 0.8 }}
                    className="absolute -top-10 left-1/2 -translate-x-1/2 px-3 py-1.5 bg-white rounded-full shadow-lg text-sm font-medium whitespace-nowrap"
                  >
                    {SPEECH_BUBBLES[bubbleIndex]}
                  </motion.div>
                )}
              </motion.div>
            </button>

            <div className="macbook-frame">
              <div
                className="notch-demo aspect-[16/10] relative cursor-pointer"
                onClick={handleNotchClick}
              >
                <div className="absolute inset-0 bg-gradient-to-b from-sky-200 via-sky-100 to-peach-100 rounded-lg" />

                <motion.div
                  className="absolute top-0 left-1/2 -translate-x-1/2 bg-black z-10"
                  initial={{ width: 160, height: 32, borderRadius: "0 0 16px 16px" }}
                  animate={{
                    width: notchExpanded ? 320 : 160,
                    height: notchExpanded ? 100 : 32,
                    borderRadius: notchExpanded
                      ? "0 0 20px 20px"
                      : "0 0 16px 16px",
                  }}
                  transition={{ type: "spring", duration: 0.4, bounce: 0.15 }}
                >
                  <div className="absolute top-2 left-1/2 -translate-x-1/2 w-3 h-3 rounded-full bg-gray-800 ring-2 ring-gray-700" />

                  {notchExpanded && (
                    <motion.div
                      initial={{ opacity: 0 }}
                      animate={{ opacity: 1 }}
                      transition={{ delay: 0.1 }}
                      className="pt-8 px-4 text-white text-xs"
                    >
                      <div className="flex items-center justify-between">
                        <div className="flex items-center gap-2">
                          <div className="w-8 h-8 bg-gradient-to-br from-pink-500 to-purple-600 rounded-md" />
                          <div>
                            <div className="font-medium">Now Playing</div>
                            <div className="text-white/60 text-[10px]">
                              Your Favorite Track
                            </div>
                          </div>
                        </div>
                        <div className="flex items-center gap-3">
                          <img
                            src="/icons/skip-back.svg"
                            alt=""
                            className="w-4 h-4 invert opacity-70"
                          />
                          <div className="w-6 h-6 bg-white rounded-full flex items-center justify-center">
                            <img
                              src="/icons/play.svg"
                              alt=""
                              className="w-3 h-3 ml-0.5"
                            />
                          </div>
                          <img
                            src="/icons/skip-forward.svg"
                            alt=""
                            className="w-4 h-4 invert opacity-70"
                          />
                        </div>
                      </div>
                      <div className="mt-3 h-1 bg-white/20 rounded-full overflow-hidden">
                        <div className="h-full w-1/3 bg-white rounded-full" />
                      </div>
                    </motion.div>
                  )}

                  {!notchExpanded && (
                    <div className="absolute bottom-1.5 left-4 right-4 flex items-center justify-between text-white/80 text-[10px]">
                      <span>Finder</span>
                      <span>98%</span>
                    </div>
                  )}
                </motion.div>

                <div className="absolute bottom-6 left-6 right-6 h-12 bg-white/30 backdrop-blur-md rounded-2xl flex items-center justify-center gap-6 px-4">
                  <div className="flex items-center gap-4">
                    <img src="/icons/finder.svg" alt="Finder" className="w-10 h-10" />
                    <img src="/icons/safari.svg" alt="Safari" className="w-10 h-10" />
                    <img src="/icons/music.svg" alt="Music" className="w-10 h-10" />
                    <img src="/icons/terminal.svg" alt="Terminal" className="w-10 h-10" />
                    <img src="/icons/settings.svg" alt="Settings" className="w-10 h-10" />
                  </div>
                </div>

                <div className="absolute bottom-2 left-1/2 -translate-x-1/2 text-white/60 text-xs">
                  Click the notch to expand
                </div>
              </div>
            </div>
          </div>
        </motion.div>

        <motion.div
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.4, duration: 0.6 }}
          className="flex flex-wrap items-center justify-center gap-6 mt-12 text-sm text-ink-light"
        >
          <div className="flex items-center gap-2">
            <img src="/icons/check-circle.svg" alt="" className="w-5 h-5 text-green-500" />
            macOS 14+
          </div>
          <div className="flex items-center gap-2">
            <img src="/icons/check-circle.svg" alt="" className="w-5 h-5 text-green-500" />
            Apple Silicon & Intel
          </div>
          <div className="flex items-center gap-2">
            <img src="/icons/check-circle.svg" alt="" className="w-5 h-5 text-green-500" />
            No subscription
          </div>
          <div className="flex items-center gap-2">
            <img src="/icons/github.svg" alt="" className="w-5 h-5" />
            <a
              href="https://github.com/DebuggedPro/notchi"
              target="_blank"
              rel="noopener noreferrer"
              className="hover:text-ink transition-colors"
            >
              Star on GitHub
            </a>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
