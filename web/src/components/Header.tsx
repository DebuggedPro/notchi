"use client";

import { useState, useCallback, useSyncExternalStore, useEffect, useRef } from "react";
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

const SCROLL_THRESHOLD = 24;

const notchSpring = {
  type: "spring" as const,
  stiffness: 320,
  damping: 32,
  mass: 0.75,
};

function subscribeScroll(onStoreChange: () => void) {
  window.addEventListener("scroll", onStoreChange, { passive: true });
  window.addEventListener("resize", onStoreChange, { passive: true });
  return () => {
    window.removeEventListener("scroll", onStoreChange);
    window.removeEventListener("resize", onStoreChange);
  };
}

function getScrollSnapshot() {
  return window.scrollY > SCROLL_THRESHOLD;
}

function getServerScrollSnapshot() {
  return false;
}

function useIsScrolled() {
  return useSyncExternalStore(
    subscribeScroll,
    getScrollSnapshot,
    getServerScrollSnapshot
  );
}

function subscribeMd(onStoreChange: () => void) {
  const mq = window.matchMedia("(min-width: 768px)");
  mq.addEventListener("change", onStoreChange);
  return () => mq.removeEventListener("change", onStoreChange);
}

function getMdSnapshot() {
  return window.matchMedia("(min-width: 768px)").matches;
}

function getServerMdSnapshot() {
  return false;
}

function useIsMd() {
  return useSyncExternalStore(subscribeMd, getMdSnapshot, getServerMdSnapshot);
}

/** True concave MacBook notch fillets — curve INWARD from bezel into the notch walls. */
function NotchEar({ side }: { side: "left" | "right" }) {
  const isLeft = side === "left";
  return (
    <motion.svg
      className={`pointer-events-none absolute top-0 z-10 ${
        isLeft
          ? "-left-[15.5px] md:-left-[19.5px]"
          : "-right-[15.5px] md:-right-[19.5px]"
      } h-4 w-4 md:h-5 md:w-5`}
      viewBox="0 0 20 20"
      aria-hidden="true"
      initial={{ opacity: 0, scale: 0.55 }}
      animate={{ opacity: 1, scale: 1 }}
      exit={{ opacity: 0, scale: 0.55 }}
      transition={notchSpring}
      style={{ transformOrigin: isLeft ? "100% 0%" : "0% 0%" }}
    >
      <path
        d={
          isLeft
            ? "M0 0C11.046 0 20 8.954 20 20V0H0Z"
            : "M20 0C8.954 0 0 8.954 0 20V0H20Z"
        }
        fill="#000000"
      />
    </motion.svg>
  );
}

function ActivityBars({
  active,
  onClick,
  dark = false,
}: {
  active: boolean;
  onClick: () => void;
  dark?: boolean;
}) {
  return (
    <button
      onClick={onClick}
      className={`relative flex h-10 w-10 items-center justify-center rounded-full transition-colors ${
        dark ? "hover:bg-white/10" : "hover:bg-black/5"
      }`}
      aria-label={active ? "Mute sounds" : "Unmute sounds"}
      title={active ? "Sound on (click to mute)" : "Sound off (click to unmute)"}
    >
      <div className="activity-bars mr-0">
        {[0, 1, 2, 3].map((i) => (
          <motion.div
            key={i}
            className="activity-bar"
            style={{
              backgroundColor: dark
                ? active
                  ? "#E4E4E7"
                  : "#71717A"
                : active
                  ? "#1D1D1F"
                  : "#CCCCCC",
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
        <div className="pointer-events-none absolute inset-0 flex items-center justify-center">
          <div
            className={`h-0.5 w-6 rotate-45 rounded-full ${
              dark ? "bg-red-400/90" : "bg-red-400"
            }`}
          />
        </div>
      )}
    </button>
  );
}

function MenuIcon({ open }: { open: boolean }) {
  return (
    <svg className="h-5 w-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
      {open ? (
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
  );
}

export default function Header() {
  const isScrolled = useIsScrolled();
  const isMd = useIsMd();
  const [isMobileMenuOpen, setIsMobileMenuOpen] = useState(false);
  const [soundActive, setSoundActive] = useState(() => {
    if (typeof window === "undefined") return true;
    initAudio();
    return isSoundEnabled();
  });
  const [borderResting, setBorderResting] = useState(false);
  const [borderBoost, setBorderBoost] = useState(false);
  const wasScrolledRef = useRef(false);
  const pathname = usePathname();
  const { triggerDownload } = useDownloadModal();

  // After the bright intro sweep, settle into a refined resting sheen
  useEffect(() => {
    const timer = window.setTimeout(() => setBorderResting(true), 1600);
    return () => window.clearTimeout(timer);
  }, []);

  // When morphing into the notch, briefly boost the border light (~0.9s)
  useEffect(() => {
    if (isScrolled && !wasScrolledRef.current) {
      setBorderBoost(true);
      const timer = window.setTimeout(() => setBorderBoost(false), 900);
      wasScrolledRef.current = true;
      return () => window.clearTimeout(timer);
    }
    if (!isScrolled) {
      wasScrolledRef.current = false;
    }
  }, [isScrolled]);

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

  const toggleMobileMenu = useCallback(() => {
    playClickPop();
    setIsMobileMenuOpen((open) => !open);
  }, []);

  const luminousBorderClass = [
    "notch-luminous-border",
    isScrolled ? "notch-luminous-border--notch" : "notch-luminous-border--pill",
    !isScrolled && borderResting ? "notch-luminous-border--rest" : "",
    borderBoost ? "notch-luminous-border--boost" : "",
  ]
    .filter(Boolean)
    .join(" ");

  return (
    <header className="pointer-events-none fixed inset-x-0 top-0 z-50 flex flex-col items-center justify-center overflow-x-clip">
      {/* Notch / pill — width uses % (never 100vw) so ears stay on-screen */}
      <motion.div
        layout
        className={`pointer-events-auto ${
          isScrolled
            ? "w-[min(calc(100%-3rem),320px)] md:w-fit"
            : "w-[min(100%-1.5rem,1100px)]"
        }`}
        initial={{ opacity: 0, y: -22, scale: 0.95 }}
        animate={{
          opacity: 1,
          y: isScrolled ? 0 : isMd ? 16 : 12,
          scale: 1,
        }}
        transition={notchSpring}
      >
        <motion.div
          layout
          className={`relative overflow-visible ${luminousBorderClass}`}
          animate={{
            backgroundColor: isScrolled
              ? "#000000"
              : "rgba(255, 255, 255, 0.92)",
            borderTopLeftRadius: isScrolled ? 0 : 9999,
            borderTopRightRadius: isScrolled ? 0 : 9999,
            borderBottomLeftRadius: isScrolled ? (isMd ? 24 : 20) : 9999,
            borderBottomRightRadius: isScrolled ? (isMd ? 24 : 20) : 9999,
            borderWidth: 0,
            boxShadow: isScrolled
              ? "0 12px 32px rgba(56, 189, 248, 0.14), 0 10px 30px rgba(0, 0, 0, 0.36)"
              : "0 0 0 1px rgba(0, 0, 0, 0.05), 0 8px 30px rgba(0, 0, 0, 0.08)",
            backdropFilter: isScrolled
              ? "blur(0px)"
              : "blur(20px) saturate(150%)",
          }}
          transition={notchSpring}
          style={{
            borderStyle: "solid",
            WebkitBackdropFilter: isScrolled
              ? "blur(0px)"
              : "blur(20px) saturate(150%)",
          }}
        >
          <AnimatePresence>
            {isScrolled && (
              <>
                <NotchEar key="ear-left" side="left" />
                <NotchEar key="ear-right" side="right" />
              </>
            )}
          </AnimatePresence>

          {/* Desktop bar */}
          <motion.div
            layout
            className="hidden items-center gap-5 px-4 md:flex lg:gap-6"
            animate={{
              height: isScrolled ? 48 : 56,
              paddingLeft: isScrolled ? 20 : 16,
              paddingRight: isScrolled ? 20 : 16,
            }}
            transition={notchSpring}
          >
            <Link href="/" className="flex shrink-0 items-center gap-2.5">
              <Image
                src={
                  isScrolled
                    ? "/brand/notchi-app-icon-dark.png"
                    : "/brand/notchi-app-icon.png"
                }
                alt="Notchi"
                width={26}
                height={26}
                className={`rounded-[6px] transition-all duration-300 ease-out ${
                  isScrolled ? "h-[26px] w-[26px]" : "h-7 w-7 rounded-[7px]"
                }`}
                priority
              />
              <AnimatePresence>
                {isScrolled && (
                  <motion.span
                    key="live-dot"
                    className="h-1.5 w-1.5 rounded-full bg-[#5AC8FA]/80 shadow-[0_0_6px_rgba(90,200,250,0.55)]"
                    aria-hidden="true"
                    initial={{ opacity: 0, scale: 0.5 }}
                    animate={{ opacity: 1, scale: 1 }}
                    exit={{ opacity: 0, scale: 0.5 }}
                    transition={notchSpring}
                  />
                )}
              </AnimatePresence>
            </Link>

            <nav className="flex items-center gap-0.5">
              {navItems.map((item) => {
                const active = pathname === item.href;
                return (
                  <Link
                    key={item.name}
                    href={item.href}
                    className={
                      isScrolled
                        ? `rounded-full px-3 py-1.5 text-[13px] font-medium transition-colors ${
                            active
                              ? "bg-white/10 text-white"
                              : "text-zinc-300 hover:bg-white/10 hover:text-white"
                          }`
                        : `nav-link ${active ? "bg-black/5" : ""}`
                    }
                  >
                    {item.name}
                  </Link>
                );
              })}
            </nav>

            <div className="ml-auto flex shrink-0 items-center gap-2">
              <ActivityBars
                active={soundActive}
                onClick={handleSoundToggle}
                dark={isScrolled}
              />
              <button
                type="button"
                onClick={handleMacDownload}
                className={
                  isScrolled
                    ? "inline-flex items-center gap-2 rounded-full bg-white px-3.5 py-1.5 text-[13px] font-semibold text-[#1D1D1F] transition-colors hover:bg-zinc-100"
                    : "btn-black-pill"
                }
              >
                <AppleIcon className="h-3.5 w-3.5 shrink-0 md:h-4 md:w-4" />
                <span>Download Notchi</span>
                {!isScrolled && <span className="ml-0.5">→</span>}
              </button>
            </div>
          </motion.div>

          {/* Mobile bar */}
          <motion.div
            layout
            className="flex w-full items-center gap-2 px-3 md:hidden"
            animate={{
              height: isScrolled ? 44 : 56,
            }}
            transition={notchSpring}
          >
            <Link href="/" className="flex min-w-0 flex-1 items-center gap-2 overflow-hidden">
              <Image
                src={
                  isScrolled
                    ? "/brand/notchi-app-icon-dark.png"
                    : "/brand/notchi-app-icon.png"
                }
                alt="Notchi"
                width={22}
                height={22}
                className={`shrink-0 rounded-[5px] transition-all duration-300 ease-out ${
                  isScrolled ? "h-[22px] w-[22px]" : "h-7 w-7 rounded-[7px]"
                }`}
                priority
              />
              <span
                className={`truncate font-semibold tracking-tight transition-colors duration-300 ease-out ${
                  isScrolled
                    ? "text-[13px] text-white"
                    : "text-[15px] text-[#1D1D1F]"
                }`}
              >
                Notchi
              </span>
            </Link>

            <div className="flex shrink-0 items-center gap-1">
              <AnimatePresence>
                {isScrolled && (
                  <motion.button
                    key="mobile-download"
                    type="button"
                    onClick={handleMacDownload}
                    className="inline-flex items-center gap-1 rounded-full bg-[#0071E3] px-2.5 py-1 text-[12px] font-semibold text-white transition-colors hover:bg-[#0077ED]"
                    initial={{ opacity: 0, scale: 0.85 }}
                    animate={{ opacity: 1, scale: 1 }}
                    exit={{ opacity: 0, scale: 0.85 }}
                    transition={notchSpring}
                  >
                    <AppleIcon className="h-3 w-3 shrink-0" />
                    Download
                  </motion.button>
                )}
              </AnimatePresence>
              <button
                type="button"
                className={`relative z-10 flex shrink-0 items-center justify-center rounded-full transition-colors ${
                  isScrolled
                    ? "h-8 w-8 text-white hover:bg-white/10"
                    : "h-10 w-10 text-[#1D1D1F] hover:bg-black/5"
                }`}
                onClick={toggleMobileMenu}
                aria-label="Toggle menu"
                aria-expanded={isMobileMenuOpen}
              >
                <MenuIcon open={isMobileMenuOpen} />
              </button>
            </div>
          </motion.div>
        </motion.div>
      </motion.div>

      {/* Mobile menu — sibling of notch so its width never shifts the notch */}
      <AnimatePresence>
        {isMobileMenuOpen && (
          <motion.div
            className={`pointer-events-auto overflow-hidden md:hidden ${
              isScrolled
                ? "mt-2 w-[min(calc(100vw-1.5rem),360px)] rounded-2xl border border-white/10 bg-[#09090b]/96 shadow-[0_16px_40px_rgba(0,0,0,0.45)] backdrop-blur-xl"
                : "mt-2 w-[min(100%-1.5rem,1100px)] rounded-2xl border border-black/5 bg-white/95 shadow-lg backdrop-blur-xl"
            }`}
            initial={{ opacity: 0, y: -10, scale: 0.95 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: -10, scale: 0.95 }}
            transition={{ duration: 0.2 }}
          >
            <nav className="flex flex-col gap-1 p-4">
              {navItems.map((item) => (
                <Link
                  key={item.name}
                  href={item.href}
                  className={`rounded-xl px-4 py-3 text-sm font-medium transition-colors ${
                    isScrolled
                      ? pathname === item.href
                        ? "bg-white/10 text-white"
                        : "text-zinc-300 hover:bg-white/10 hover:text-white"
                      : pathname === item.href
                        ? "bg-black/5 text-[#1D1D1F]"
                        : "text-[#6E6E73] hover:bg-black/5 hover:text-[#1D1D1F]"
                  }`}
                  onClick={() => setIsMobileMenuOpen(false)}
                >
                  {item.name}
                </Link>
              ))}
              <div
                className={`mt-2 flex items-center justify-between border-t px-4 py-3 pt-4 ${
                  isScrolled ? "border-white/10" : "border-black/5"
                }`}
              >
                <span
                  className={`text-sm ${
                    isScrolled ? "text-zinc-400" : "text-[#6E6E73]"
                  }`}
                >
                  Sound effects
                </span>
                <ActivityBars
                  active={soundActive}
                  onClick={handleSoundToggle}
                  dark={isScrolled}
                />
              </div>
              <button
                type="button"
                className={`mt-3 flex w-full items-center justify-center gap-2 text-center ${
                  isScrolled
                    ? "rounded-full bg-white px-4 py-3 text-sm font-semibold text-[#1D1D1F]"
                    : "btn-blue"
                }`}
                onClick={handleMacDownload}
              >
                <AppleIcon className="h-4 w-4 shrink-0" />
                Download Notchi
              </button>
            </nav>
          </motion.div>
        )}
      </AnimatePresence>
    </header>
  );
}
